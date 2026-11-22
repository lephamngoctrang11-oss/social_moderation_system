import 'package:admin_frontend/features/dashboard/models/analytics_item.dart';
import 'package:flutter/material.dart';

class DashboardAnalyticsState {}

class AnalyticsInitial extends DashboardAnalyticsState {}

class AnalyticsLoading extends DashboardAnalyticsState {}

class AnalyticsLoaded extends DashboardAnalyticsState {
  final List<AnalyticsItem> analytics;
  final String filterType;
  AnalyticsLoaded(this.analytics, this.filterType);
}

class AnalyticsError extends DashboardAnalyticsState {
  final String message;
  AnalyticsError(this.message);
}

Future<void> pickDate(
  BuildContext context,
  TextEditingController controller,
) async {
  final now = DateTime.now();

  final picked = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: DateTime(2020),
    lastDate: DateTime(now.year + 5),
  );

  if (picked != null) {
    controller.text =
        "${picked.year.toString().padLeft(4, '0')}-"
        "${picked.month.toString().padLeft(2, '0')}-"
        "${picked.day.toString().padLeft(2, '0')}";
  }
}
