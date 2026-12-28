import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/audit_service.dart';
import '../../../shared/models/audit_entry.dart';
import '../../access_control/providers/access_providers.dart';
import '../../authentication/providers/auth_providers.dart';

final auditServiceProvider = Provider<AuditService>(
  (ref) => AuditService(ref.watch(firestoreProvider)),
);

/// Writes an audit line for the signed-in user. Call it like:
/// ref.read(auditLoggerProvider).log(action: 'status_changed', ...)
class AuditLogger {
  AuditLogger(this._ref);

  final Ref _ref;

  Future<void> log({
    required String action,
    required String details,
    String applicationId = '',
  }) async {
    final profile = _ref.read(userProfileProvider).value;
    if (profile == null) return;
    await _ref
        .read(auditServiceProvider)
        .log(
          actorId: profile.uid,
          actorName: profile.fullName,
          actorRole: profile.role,
          action: action,
          details: details,
          applicationId: applicationId,
        );
  }
}

final auditLoggerProvider = Provider<AuditLogger>((ref) => AuditLogger(ref));

/// Admin: the activity log.
final auditLogsProvider = StreamProvider.autoDispose<List<AuditEntry>>(
  (ref) => ref.watch(auditServiceProvider).watchRecent(),
);
