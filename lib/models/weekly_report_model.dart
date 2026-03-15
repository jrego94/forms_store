enum WeeklyReportStatus {
  inProgress,
  pending,
  prepared,
}

class WeeklyReportModel {
  final String weeklyKey;
  final DateTime startDate;
  final DateTime endDate;
  final WeeklyReportStatus status;

  const WeeklyReportModel({
    required this.weeklyKey,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'weeklyKey': weeklyKey,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'status': status.name,
    };
  }

  factory WeeklyReportModel.fromMap(Map<String, dynamic> map) {
    final statusName = map['status'] ?? WeeklyReportStatus.pending.name;

    return WeeklyReportModel(
      weeklyKey: map['weeklyKey'] ?? '',
      startDate: DateTime.parse(map['startDate']),
      endDate: DateTime.parse(map['endDate']),
      status: WeeklyReportStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => WeeklyReportStatus.pending,
      ),
    );
  }

  WeeklyReportModel copyWith({
    String? weeklyKey,
    DateTime? startDate,
    DateTime? endDate,
    WeeklyReportStatus? status,
  }) {
    return WeeklyReportModel(
      weeklyKey: weeklyKey ?? this.weeklyKey,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
    );
  }
}
