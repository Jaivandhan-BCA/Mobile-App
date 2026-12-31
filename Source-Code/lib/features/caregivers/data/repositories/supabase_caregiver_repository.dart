import 'package:caresync/core/error/error_mapper.dart';
import 'package:caresync/core/error/failure.dart';
import 'package:caresync/core/error/result.dart';
import 'package:caresync/core/logging/app_logger.dart';
import 'package:caresync/features/auth/domain/entities/app_role.dart';
import 'package:caresync/features/caregivers/data/datasources/supabase_caregiver_datasource.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_invitation.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_member.dart';
import 'package:caresync/features/caregivers/domain/repositories/caregiver_repository.dart';

/// Supabase-backed implementation of [CaregiverRepository].
class SupabaseCaregiverRepository implements CaregiverRepository {
  SupabaseCaregiverRepository({
    required SupabaseCaregiverDataSource? dataSource,
    required AppLogger logger,
  }) : _dataSource = dataSource,
       _logger = logger;

  final SupabaseCaregiverDataSource? _dataSource;
  final AppLogger _logger;

  static const _notConfigured = Err<Never>(
    ConfigurationFailure(
      message: 'Supabase is not configured for this environment.',
    ),
  );

  @override
  Future<Result<List<CaregiverMember>>> loadMembers({
    required String householdId,
  }) => _guard('loadMembers', (ds) => ds.loadMembers(householdId: householdId));

  @override
  Future<Result<List<CaregiverInvitation>>> loadInvitations({
    required String householdId,
  }) => _guard(
    'loadInvitations',
    (ds) => ds.loadInvitations(householdId: householdId),
  );

  @override
  Future<Result<CaregiverInvitation>> sendInvitation({
    required String householdId,
    required String email,
    required AppRole role,
    required List<String> recipientIds,
  }) => _guard(
    'sendInvitation',
    (ds) => ds.sendInvitation(
      householdId: householdId,
      email: email,
      role: role,
      recipientIds: recipientIds,
    ),
  );

  @override
  Future<Result<CaregiverMember>> acceptInvitation({
    required String rawToken,
  }) => _guard(
    'acceptInvitation',
    (ds) => ds.acceptInvitation(rawToken: rawToken),
  );

  @override
  Future<Result<void>> revokeInvitation({
    required String householdId,
    required String invitationId,
  }) => _guard(
    'revokeInvitation',
    (ds) => ds.revokeInvitation(
      householdId: householdId,
      invitationId: invitationId,
    ),
  );

  @override
  Future<Result<void>> updateMemberRole({
    required String householdId,
    required String memberId,
    required AppRole newRole,
  }) => _guard(
    'updateMemberRole',
    (ds) => ds.updateMemberRole(
      householdId: householdId,
      memberId: memberId,
      newRole: newRole,
    ),
  );

  @override
  Future<Result<void>> updateRecipientAssignments({
    required String householdId,
    required String memberId,
    required List<String> recipientIds,
  }) => _guard(
    'updateRecipientAssignments',
    (ds) => ds.updateRecipientAssignments(
      householdId: householdId,
      memberId: memberId,
      recipientIds: recipientIds,
    ),
  );

  @override
  Future<Result<void>> removeMemberAccess({
    required String householdId,
    required String memberId,
  }) => _guard(
    'removeMemberAccess',
    (ds) => ds.removeMemberAccess(householdId: householdId, memberId: memberId),
  );

  Future<Result<T>> _guard<T>(
    String operation,
    Future<T> Function(SupabaseCaregiverDataSource ds) call,
  ) async {
    final ds = _dataSource;
    if (ds == null) {
      return Err<T>(_notConfigured.failure);
    }

    try {
      final value = await call(ds);
      return Success(value);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'CaregiverRepository.$operation failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Err(mapExceptionToFailure(error));
    }
  }
}
