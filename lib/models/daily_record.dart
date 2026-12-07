import 'shift_entry.dart';

class DailyRecord {
  final DateTime date;
  final bool isHolidayOverride;
  final String? holidayNote;
  final ShiftEntry? morningShift;
  final ShiftEntry? eveningShift;

  DailyRecord({
    required this.date,
    this.isHolidayOverride = false,
    this.holidayNote,
    this.morningShift,
    this.eveningShift,
  });

  String get dateKey =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  double get totalWorkedHours =>
      (morningShift?.workedHours ?? 0.0) + (eveningShift?.workedHours ?? 0.0);

  bool get hasAnyAttendance =>
      (morningShift != null && morningShift!.workedHours > 0) ||
      (eveningShift != null && eveningShift!.workedHours > 0);

  Map<String, dynamic> toJson() => {
        'date': dateKey,
        'isHolidayOverride': isHolidayOverride,
        'holidayNote': holidayNote,
        'morningShift': morningShift?.toJson(),
        'eveningShift': eveningShift?.toJson(),
      };

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    final dateParts = (json['date'] as String).split('-');
    final date = DateTime(
      int.parse(dateParts[0]),
      int.parse(dateParts[1]),
      int.parse(dateParts[2]),
    );

    return DailyRecord(
      date: date,
      isHolidayOverride: (json['isHolidayOverride'] as bool?) ?? false,
      holidayNote: json['holidayNote'] as String?,
      morningShift: json['morningShift'] != null
          ? ShiftEntry.fromJson(json['morningShift'] as Map<String, dynamic>)
          : null,
      eveningShift: json['eveningShift'] != null
          ? ShiftEntry.fromJson(json['eveningShift'] as Map<String, dynamic>)
          : null,
    );
  }

  DailyRecord copyWith({
    DateTime? date,
    bool? isHolidayOverride,
    String? holidayNote,
    ShiftEntry? morningShift,
    ShiftEntry? eveningShift,
    bool clearMorning = false,
    bool clearEvening = false,
  }) {
    return DailyRecord(
      date: date ?? this.date,
      isHolidayOverride: isHolidayOverride ?? this.isHolidayOverride,
      holidayNote: holidayNote ?? this.holidayNote,
      morningShift: clearMorning ? null : (morningShift ?? this.morningShift),
      eveningShift: clearEvening ? null : (eveningShift ?? this.eveningShift),
    );
  }
}
