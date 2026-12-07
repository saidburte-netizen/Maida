import 'package:flutter/widgets.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';

String accountDeletionStatusText(
  BuildContext context,
  AccountDeletionStatus status,
) {
  return switch (status) {
    AccountDeletionStatus.pending => context.l10n.deletionStatusPending,
    AccountDeletionStatus.processing => context.l10n.deletionStatusProcessing,
    AccountDeletionStatus.completed => context.l10n.deletionStatusCompleted,
    AccountDeletionStatus.rejected => context.l10n.deletionStatusRejected,
    AccountDeletionStatus.unknown => context.l10n.statusUnknown,
  };
}
