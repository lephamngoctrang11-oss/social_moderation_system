abstract class ModerationEvent {}

class FetchPendingWarnings extends ModerationEvent {}

class ResolveWarningEvent extends ModerationEvent {
  final int warningId;
  final int adminId;
  final bool approve;
  final String actionName;
  final String notes;
  final String accountAction;

  ResolveWarningEvent({
    required this.warningId,
    required this.adminId,
    required this.approve,
    required this.actionName,
    required this.notes,
    this.accountAction = 'NONE',
  });
}
