import 'package:flutter/material.dart';

class SpecificHoliday {
  final DateTime date;
  final String title;

  SpecificHoliday({required this.date, required this.title});

  String get dateKey =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'date': dateKey,
        'title': title,
      };

  factory SpecificHoliday.fromJson(Map<String, dynamic> json) {
    final parts = (json['date'] as String).split('-');
    return SpecificHoliday(
      date: DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
      title: json['title'] as String,
    );
  }
}

class AppSettings {
  final int monthStartDay;
  final int monthEndDay;
  final Set<int> weeklyOffDays;
  final List<SpecificHoliday> specificHolidays;

  // Official Working Hours
  final TimeOfDay morningOfficialStart;
  final TimeOfDay morningOfficialEnd;
  final TimeOfDay eveningOfficialStart;
  final TimeOfDay eveningOfficialEnd;

  // Personal Profile (displayed on PDF reports)
  final String fullName;
  final String jobTitle;
  final String employeeId;
  final String phone;
  final String companyName;

  AppSettings({
    this.monthStartDay = 1,
    this.monthEndDay = 30,
    this.weeklyOffDays = const {DateTime.friday, DateTime.saturday},
    this.specificHolidays = const [],
    this.morningOfficialStart = const TimeOfDay(hour: 8, minute: 0),
    this.morningOfficialEnd = const TimeOfDay(hour: 14, minute: 0),
    this.eveningOfficialStart = const TimeOfDay(hour: 16, minute: 0),
    this.eveningOfficialEnd = const TimeOfDay(hour: 22, minute: 0),
    this.fullName = '',
    this.jobTitle = '',
    this.employeeId = '',
    this.phone = '',
    this.companyName = '',
  });

  bool get hasProfileInfo =>
      fullName.trim().isNotEmpty ||
      jobTitle.trim().isNotEmpty ||
      employeeId.trim().isNotEmpty ||
      phone.trim().isNotEmpty ||
      companyName.trim().isNotEmpty;

  bool isWeeklyHoliday(DateTime date) {
    return weeklyOffDays.contains(date.weekday);
  }

  SpecificHoliday? getSpecificHoliday(DateTime date) {
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    for (final h in specificHolidays) {
      if (h.dateKey == key) return h;
    }
    return null;
  }

  bool isHoliday(DateTime date) {
    return isWeeklyHoliday(date) || getSpecificHoliday(date) != null;
  }

  double get officialMorningHours {
    final startMin = morningOfficialStart.hour * 60 + morningOfficialStart.minute;
    final endMin = morningOfficialEnd.hour * 60 + morningOfficialEnd.minute;
    return (endMin > startMin) ? (endMin - startMin) / 60.0 : 0.0;
  }

  double get officialEveningHours {
    final startMin = eveningOfficialStart.hour * 60 + eveningOfficialStart.minute;
    final endMin = eveningOfficialEnd.hour * 60 + eveningOfficialEnd.minute;
    return (endMin > startMin) ? (endMin - startMin) / 60.0 : 0.0;
  }

  double get targetDailyHours => officialMorningHours + officialEveningHours;

  Map<String, dynamic> toJson() => {
        'monthStartDay': monthStartDay,
        'monthEndDay': monthEndDay,
        'weeklyOffDays': weeklyOffDays.toList(),
        'specificHolidays': specificHolidays.map((h) => h.toJson()).toList(),
        'mStartH': morningOfficialStart.hour,
        'mStartM': morningOfficialStart.minute,
        'mEndH': morningOfficialEnd.hour,
        'mEndM': morningOfficialEnd.minute,
        'eStartH': eveningOfficialStart.hour,
        'eStartM': eveningOfficialStart.minute,
        'eEndH': eveningOfficialEnd.hour,
        'eEndM': eveningOfficialEnd.minute,
        'fullName': fullName,
        'jobTitle': jobTitle,
        'employeeId': employeeId,
        'phone': phone,
        'companyName': companyName,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawWeekly = json['weeklyOffDays'] as List<dynamic>?;
    final weekly = rawWeekly != null
        ? rawWeekly.map((e) => e as int).toSet()
        : {DateTime.friday, DateTime.saturday};

    final rawHolidays = json['specificHolidays'] as List<dynamic>?;
    final holidays = rawHolidays != null
        ? rawHolidays.map((e) => SpecificHoliday.fromJson(e as Map<String, dynamic>)).toList()
        : <SpecificHoliday>[];

    return AppSettings(
      monthStartDay: (json['monthStartDay'] as int?) ?? 1,
      monthEndDay: (json['monthEndDay'] as int?) ?? 30,
      weeklyOffDays: weekly,
      specificHolidays: holidays,
      morningOfficialStart: TimeOfDay(
        hour: (json['mStartH'] as int?) ?? 8,
        minute: (json['mStartM'] as int?) ?? 0,
      ),
      morningOfficialEnd: TimeOfDay(
        hour: (json['mEndH'] as int?) ?? 14,
        minute: (json['mEndM'] as int?) ?? 0,
      ),
      eveningOfficialStart: TimeOfDay(
        hour: (json['eStartH'] as int?) ?? 16,
        minute: (json['eStartM'] as int?) ?? 0,
      ),
      eveningOfficialEnd: TimeOfDay(
        hour: (json['eEndH'] as int?) ?? 22,
        minute: (json['eEndM'] as int?) ?? 0,
      ),
      fullName: (json['fullName'] as String?) ?? '',
      jobTitle: (json['jobTitle'] as String?) ?? '',
      employeeId: (json['employeeId'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      companyName: (json['companyName'] as String?) ?? '',
    );
  }

  AppSettings copyWith({
    int? monthStartDay,
    int? monthEndDay,
    Set<int>? weeklyOffDays,
    List<SpecificHoliday>? specificHolidays,
    TimeOfDay? morningOfficialStart,
    TimeOfDay? morningOfficialEnd,
    TimeOfDay? eveningOfficialStart,
    TimeOfDay? eveningOfficialEnd,
    String? fullName,
    String? jobTitle,
    String? employeeId,
    String? phone,
    String? companyName,
  }) {
    return AppSettings(
      monthStartDay: monthStartDay ?? this.monthStartDay,
      monthEndDay: monthEndDay ?? this.monthEndDay,
      weeklyOffDays: weeklyOffDays ?? this.weeklyOffDays,
      specificHolidays: specificHolidays ?? this.specificHolidays,
      morningOfficialStart: morningOfficialStart ?? this.morningOfficialStart,
      morningOfficialEnd: morningOfficialEnd ?? this.morningOfficialEnd,
      eveningOfficialStart: eveningOfficialStart ?? this.eveningOfficialStart,
      eveningOfficialEnd: eveningOfficialEnd ?? this.eveningOfficialEnd,
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle ?? this.jobTitle,
      employeeId: employeeId ?? this.employeeId,
      phone: phone ?? this.phone,
      companyName: companyName ?? this.companyName,
    );
  }
}
