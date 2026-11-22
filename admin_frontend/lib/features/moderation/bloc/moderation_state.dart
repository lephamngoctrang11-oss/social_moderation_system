import '../models/warning_model.dart';

abstract class ModerationState {}

class ModerationInitial extends ModerationState {}

class ModerationLoading extends ModerationState {}

class ModerationLoaded extends ModerationState {
  final List<WarningModel> warnings;
  ModerationLoaded(this.warnings);
}

class ModerationActionSuccess extends ModerationState {
  final String message;
  ModerationActionSuccess(this.message);
}

class ModerationError extends ModerationState {
  final String message;
  ModerationError(this.message);
}
