abstract class ModerationEvent {}

class FetchPendingWarnings extends ModerationEvent {}

class ResolveWarningEvent extends ModerationEvent {
  final int warningId;
  final bool approve;
  final String actionName;
  final int adminId;

  ResolveWarningEvent({
    required this.warningId,
    required this.approve,
    required this.actionName,
    required this.adminId,
  });
}
