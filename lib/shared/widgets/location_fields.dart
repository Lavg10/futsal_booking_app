import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/location/location_providers.dart';
import '../../core/location/location_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import 'app_text_field.dart';

class LocationFields extends ConsumerStatefulWidget {
  const LocationFields({
    super.key,
    required this.latitudeController,
    required this.longitudeController,
  });

  final TextEditingController latitudeController;
  final TextEditingController longitudeController;

  @override
  ConsumerState<LocationFields> createState() => _LocationFieldsState();
}

class _LocationFieldsState extends ConsumerState<LocationFields> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  final _locationFieldKey = GlobalKey<FormFieldState<String>>();

  Timer? _debounce;
  bool _loadingGps = false;
  bool _searching = false;
  List<LocationSuggestion> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus && _suggestions.isNotEmpty) {
      setState(() => _suggestions = const []);
    }
  }

  bool get _hasValidCoordinates {
    if (Validators.latitude(widget.latitudeController.text) != null) {
      return false;
    }
    if (Validators.longitude(widget.longitudeController.text) != null) {
      return false;
    }
    return double.tryParse(widget.latitudeController.text.trim()) != null &&
        double.tryParse(widget.longitudeController.text.trim()) != null;
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    widget.latitudeController.clear();
    widget.longitudeController.clear();

    final query = value.trim();
    if (query.length < 3) {
      setState(() {
        _searching = false;
        _suggestions = const [];
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 600), () => _search(query));
  }

  Future<void> _search(String query) async {
    if (!mounted) return;
    setState(() => _searching = true);
    final results =
        await ref.read(locationServiceProvider).searchPlaces(query);
    if (!mounted) return;
    if (_searchController.text.trim() != query) return;
    setState(() {
      _searching = false;
      _suggestions = results;
    });
  }

  void _selectSuggestion(LocationSuggestion suggestion) {
    widget.latitudeController.text = suggestion.latitude.toStringAsFixed(6);
    widget.longitudeController.text = suggestion.longitude.toStringAsFixed(6);
    setState(() {
      _searchController.text = suggestion.label;
      _suggestions = const [];
      _searching = false;
    });
    _focusNode.unfocus();
    _locationFieldKey.currentState?.validate();
  }

  Future<void> _useGps() async {
    setState(() => _loadingGps = true);
    final coordinates =
        await ref.read(locationServiceProvider).getCurrentLocation();
    if (!mounted) return;
    setState(() => _loadingGps = false);

    if (coordinates == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location unavailable. Please search for your location instead.',
          ),
        ),
      );
      return;
    }

    final label = coordinates.name ?? 'Current location';
    widget.latitudeController.text = coordinates.latitude.toStringAsFixed(6);
    widget.longitudeController.text = coordinates.longitude.toStringAsFixed(6);
    setState(() {
      _searchController.text = label;
      _suggestions = const [];
      _searching = false;
    });
    _focusNode.unfocus();
    _locationFieldKey.currentState?.validate();
  }

  String? _validateLocation(String? _) {
    if (_hasValidCoordinates) return null;
    return 'Search and select a location from the suggestions, or use GPS.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Location',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: _loadingGps ? null : _useGps,
              icon: _loadingGps
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: const Text('Use GPS'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FormField<String>(
          key: _locationFieldKey,
          validator: _validateLocation,
          builder: (state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  label: 'Search location',
                  hint: 'Type a place, e.g. Dhanmondi, Dhaka',
                  prefixIcon: Icons.search,
                  onChanged: _onQueryChanged,
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                  errorText: state.errorText,
                ),
                if (_suggestions.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.only(top: 4, bottom: 8),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final suggestion in _suggestions)
                          ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.place_outlined,
                              size: 20,
                            ),
                            title: Text(
                              suggestion.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _selectSuggestion(suggestion),
                          ),
                      ],
                    ),
                  ),
                if (_hasValidCoordinates)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Pinned coordinates: '
                            '${widget.latitudeController.text}, '
                            '${widget.longitudeController.text}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
