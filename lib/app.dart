import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/owner/providers/owner_providers.dart';

class FutsalApp extends ConsumerWidget {
  const FutsalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ownerGroundSyncProvider);
    return MaterialApp.router(
      title: 'Futsal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
