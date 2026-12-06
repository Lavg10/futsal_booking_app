import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_section.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/owner_repository.dart';
import '../../domain/owner_application.dart';

class OwnerBusinessProfileSection extends ConsumerStatefulWidget {
  const OwnerBusinessProfileSection({super.key});

  @override
  ConsumerState<OwnerBusinessProfileSection> createState() =>
      _OwnerBusinessProfileSectionState();
}

class _OwnerBusinessProfileSectionState
    extends ConsumerState<OwnerBusinessProfileSection> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    super.dispose();
  }

  void _syncFromApplication(OwnerApplication application) {
    if (_initialized) return;
    _businessNameController.text = application.businessName;
    _initialized = true;
  }

  Future<void> _save(OwnerApplication application) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(ownerRepositoryProvider)
          .updateBusinessName(
            uid: application.uid,
            businessName: _businessNameController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business details updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update business details: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final applicationAsync = ref.watch(myOwnerApplicationProvider);

    return applicationAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => AppSection(
        title: 'Business details',
        icon: Icons.storefront_outlined,
        children: [
          Text(
            'Could not load business details: $error',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
      data: (application) {
        if (application == null) {
          return const AppSection(
            title: 'Business details',
            icon: Icons.storefront_outlined,
            children: [
              Text(
                'No business application was found for this account.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          );
        }

        _syncFromApplication(application);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Form(
              key: _formKey,
              child: AppSection(
                title: 'Business details',
                icon: Icons.storefront_outlined,
                subtitle: 'Shown to players browsing your futsal',
                children: [
                  AppTextField(
                    controller: _businessNameController,
                    label: 'Business name',
                    prefixIcon: Icons.sports_soccer,
                    validator: (value) =>
                        Validators.required(value, 'Business name'),
                  ),
                  _InfoRow(
                    label: 'Registration no.',
                    value: application.registrationNumber,
                  ),
                  _InfoRow(label: 'Address', value: application.address),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppSection(
              title: 'Documents',
              icon: Icons.description_outlined,
              subtitle: 'Tap a document to view it',
              children: [
                _DocumentTile(
                  label: 'Identity proof',
                  url: application.documents.idProofUrl,
                ),
                const SizedBox(height: 10),
                _DocumentTile(
                  label: 'Business registration',
                  url: application.documents.businessRegistrationUrl,
                ),
                const SizedBox(height: 10),
                _DocumentTile(
                  label: 'Venue proof',
                  url: application.documents.venueProofUrl,
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Save business details',
              icon: Icons.check,
              loading: _saving,
              onPressed: () => _save(application),
            ),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    final hasUrl = url.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: hasUrl ? AppColors.surfaceBright : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.description_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(label),
        subtitle: Text(hasUrl ? 'Tap to view' : 'Not uploaded'),
        trailing: hasUrl
            ? const Icon(Icons.open_in_new, color: AppColors.primary)
            : const Icon(Icons.close, color: AppColors.textSecondary),
        onTap: hasUrl
            ? () {
                showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    child: InteractiveViewer(child: Image.network(url)),
                  ),
                );
              }
            : null,
      ),
    );
  }
}
