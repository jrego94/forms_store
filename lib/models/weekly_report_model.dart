enum WeeklyReportStatus {
  inProgress,
  pending,
  prepared,
  sent,
  failed,
}

class WeeklyReportModel {
  final String weeklyKey;
  final DateTime startDate;
  final DateTime endDate;
  final WeeklyReportStatus status;
  final DateTime? sentAt;
  final String? lastError;

  const WeeklyReportModel({
    required this.weeklyKey,
    required this.startDate,
    required this.endDate,
    required this.status,
    this.sentAt,
    this.lastError,
  });

  Map<String, dynamic> toMap() {
    return {
      'weeklyKey': weeklyKey,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'status': status.name,
      'sentAt': sentAt?.toIso8601String(),
      'lastError': lastError,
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
      sentAt: map['sentAt'] != null ? DateTime.tryParse(map['sentAt']) : null,
      lastError: map['lastError'],
    );
  }

  WeeklyReportModel copyWith({
    String? weeklyKey,
    DateTime? startDate,
    DateTime? endDate,
    WeeklyReportStatus? status,
    DateTime? sentAt,
    String? lastError,
    bool clearSentAt = false,
    bool clearLastError = false,
  }) {
    return WeeklyReportModel(
      weeklyKey: weeklyKey ?? this.weeklyKey,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      sentAt: clearSentAt ? null : (sentAt ?? this.sentAt),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}
