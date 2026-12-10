import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';

class NeedsChangesScreen extends ConsumerWidget {
  const NeedsChangesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text('Changes needed')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.fact_check_outlined, size: 48),
              const SizedBox(height: 16),
              Text(
                'Your registration needs changes. Please review and resubmit your details.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.go('/register'),
                  child: Text('Review details'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => ref.read(authRepositoryProvider).signOut(),
                  child: Text(context.l10n.logout),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
