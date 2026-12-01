import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../data/ground_repository.dart';
import 'ground_editor_screen.dart';

class GroundEditorRoute extends ConsumerWidget {
  const GroundEditorRoute({super.key, required this.groundId});

  final String groundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groundAsync = ref.watch(groundDetailProvider(groundId));
    return groundAsync.when(
      loading: () => const _EditorShell(
        title: 'Edit ground',
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _EditorShell(
        title: 'Edit ground',
        child: AppEmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load ground',
          message: '$error',
          action: AppButton(
            label: 'Try again',
            icon: Icons.refresh,
            expanded: false,
            onPressed: () => ref.invalidate(groundDetailProvider(groundId)),
          ),
        ),
      ),
      data: (ground) {
        if (ground == null) {
          return const _EditorShell(
            title: 'Ground not found',
            child: AppEmptyState(
              icon: Icons.search_off,
              title: 'Ground not found',
              message: 'This ground no longer exists.',
            ),
          );
        }
        return GroundEditorScreen(ground: ground);
      },
    );
  }
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: child),
    );
  }
}
