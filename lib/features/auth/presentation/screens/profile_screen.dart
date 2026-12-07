import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_section.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/location_fields.dart';
import '../../../../shared/utils/logout_dialog.dart';
import '../../../owner/presentation/widgets/owner_business_profile_section.dart';
import '../../domain/app_user.dart';
import '../../providers/auth_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  void _syncFromUser(AppUser user) {
    if (_initialized) return;
    _nameController.text = user.displayName;
    _phoneController.text = user.phoneNumber;
    if (user.latitude != null) {
      _latitudeController.text = user.latitude!.toStringAsFixed(6);
    }
    if (user.longitude != null) {
      _longitudeController.text = user.longitude!.toStringAsFixed(6);
    }
    _initialized = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .updateProfile(
            uid: user.uid,
            displayName: _nameController.text,
            phoneNumber: _phoneController.text,
            latitude: double.tryParse(_latitudeController.text.trim()),
            longitude: double.tryParse(_longitudeController.text.trim()),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update profile: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    _syncFromUser(user);

    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _ProfileHeader(user: user),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: AppSection(
              title: 'Account details',
              icon: Icons.person_outline,
              subtitle: 'Update your name and contact number',
              children: [
                AppTextField(
                  controller: _nameController,
                  label: 'Full name',
                  prefixIcon: Icons.badge_outlined,
                  validator: (value) => Validators.required(value, 'Name'),
                ),
                AppTextField(
                  controller: _phoneController,
                  label: 'Phone number',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppSection(
            title: 'Your location',
            icon: Icons.location_on_outlined,
            subtitle: 'Used to show and share nearby grounds',
            children: [
              LocationFields(
                latitudeController: _latitudeController,
                longitudeController: _longitudeController,
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Save changes',
            icon: Icons.check,
            loading: _saving,
            onPressed: _save,
          ),
          if (user.role == AppRole.owner) ...[
            const SizedBox(height: 24),
            const OwnerBusinessProfileSection(),
          ],
          const SizedBox(height: 12),
          AppButton(
            label: 'Sign out',
            variant: AppButtonVariant.outlined,
            icon: Icons.logout_outlined,
            onPressed: () => confirmAndSignOut(
              context,
              onConfirm: () => ref.read(authRepositoryProvider).signOut(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.displayName.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26004734),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 62,
            width: 62,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName.trim().isEmpty
                      ? 'Your profile'
                      : user.displayName.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _roleLabel(user),
                  style: const TextStyle(
                    color: Color(0xB3EAF6F0),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.alternate_email,
                      size: 14,
                      color: Color(0xB3EAF6F0),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        user.email.trim().isEmpty ? 'No email' : user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(AppUser user) {
    if (user.isAdmin) return 'Administrator';
    if (user.role == AppRole.owner) return 'Futsal owner';
    return 'Player';
  }
}
