class DashboardAnalyticsEvent {}

class FetchAnalytics extends DashboardAnalyticsEvent {
  final String filterType;
  final String? startDate;
  final String? endDate;
  FetchAnalytics({this.filterType = "week", this.startDate, this.endDate});
}
