import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/supermarket.dart';

class SupermarketStat {
  final Supermarket supermarket;
  double workedHours = 0.0;
  int delayMinutes = 0;
  int shiftCount = 0;

  SupermarketStat({required this.supermarket});
}

class AttendanceSummary {
  final DateTime fromDate;
  final DateTime toDate;
  final int totalCalendarDays;
  final int elapsedCalendarDays;
  final int holidayDays;
  final int elapsedWorkDays;
  final int totalWorkDaysInRange;
  final int attendedDays;
  final int absentDays;
  final double totalWorkedHours;
  final double totalExpectedHours;
  final int totalDelayMinutes;
  final double attendanceRateHours;
  final double attendanceRateDays;
  final List<SupermarketStat> supermarketStats;
  final List<DailyRecord> periodRecords;
  final bool hasAnyData;

  int get workDaysExpected => totalWorkDaysInRange;

  AttendanceSummary({
    required this.fromDate,
    required this.toDate,
    required this.totalCalendarDays,
    required this.elapsedCalendarDays,
    required this.holidayDays,
    required this.elapsedWorkDays,
    required this.totalWorkDaysInRange,
    required this.attendedDays,
    required this.absentDays,
    required this.totalWorkedHours,
    required this.totalExpectedHours,
    required this.totalDelayMinutes,
    required this.attendanceRateHours,
    required this.attendanceRateDays,
    required this.supermarketStats,
    required this.periodRecords,
    required this.hasAnyData,
  });

  String get delayFormatted {
    if (totalDelayMinutes == 0) return '0 دقيقة';
    final hours = totalDelayMinutes ~/ 60;
    final mins = totalDelayMinutes % 60;
    if (hours > 0 && mins > 0) {
      return '$hours س و $mins د';
    } else if (hours > 0) {
      return '$hours ساعة';
    }
    return '$mins دقيقة';
  }
}

class AnalyticsEngine {
  static AttendanceSummary calculate({
    required DateTime fromDate,
    required DateTime toDate,
    required Map<String, DailyRecord> records,
    required AppSettings settings,
    required List<Supermarket> supermarkets,
    String? filterSupermarketId,
  }) {
    final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final end = DateTime(toDate.year, toDate.month, toDate.day);
    final totalDays = end.difference(start).inDays + 1;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int totalHolidays = 0;
    int elapsedCalendarDays = 0;
    int elapsedHolidayDays = 0;
    int attendedDays = 0;
    int absentDays = 0;
    double totalWorkedHours = 0.0;
    int totalDelayMinutes = 0;

    final smStatsMap = <String, SupermarketStat>{};
    for (final sm in supermarkets) {
      smStatsMap[sm.id] = SupermarketStat(supermarket: sm);
    }

    final List<DailyRecord> periodRecords = [];

    for (int i = 0; i < totalDays; i++) {
      final current = start.add(Duration(days: i));
      final isElapsed = !current.isAfter(today);
      if (isElapsed) {
        elapsedCalendarDays++;
      }

      final dateKey =
          '${current.year.toString().padLeft(4, '0')}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';

      DailyRecord record = records[dateKey] ?? DailyRecord(date: current);

      final bool isConfigHoliday = settings.isHoliday(current);
      final bool isEffectiveHoliday = record.isHolidayOverride || isConfigHoliday;

      if (isEffectiveHoliday) {
        totalHolidays++;
        if (isElapsed) {
          elapsedHolidayDays++;
        }
        if (record.holidayNote == null) {
          final specific = settings.getSpecificHoliday(current);
          if (specific != null) {
            record = record.copyWith(holidayNote: specific.title);
          } else if (settings.isWeeklyHoliday(current)) {
            record = record.copyWith(holidayNote: 'عطلة أسبوعية');
          }
        }
      }

      periodRecords.add(record);

      bool dayHasAttended = false;

      // Morning shift
      if (record.morningShift != null) {
        final m = record.morningShift!;
        if (filterSupermarketId == null || m.supermarketId == filterSupermarketId) {
          final hours = m.workedHours;
          if (hours > 0) {
            totalWorkedHours += hours;
            dayHasAttended = true;
          }
          final delay = m.calculateDelayMinutes(settings.morningOfficialStart);
          totalDelayMinutes += delay;

          if (smStatsMap.containsKey(m.supermarketId)) {
            final st = smStatsMap[m.supermarketId]!;
            st.workedHours += hours;
            st.delayMinutes += delay;
            if (hours > 0) st.shiftCount++;
          }
        }
      }

      // Evening shift
      if (record.eveningShift != null) {
        final e = record.eveningShift!;
        if (filterSupermarketId == null || e.supermarketId == filterSupermarketId) {
          final hours = e.workedHours;
          if (hours > 0) {
            totalWorkedHours += hours;
            dayHasAttended = true;
          }
          final delay = e.calculateDelayMinutes(settings.eveningOfficialStart);
          totalDelayMinutes += delay;

          if (smStatsMap.containsKey(e.supermarketId)) {
            final st = smStatsMap[e.supermarketId]!;
            st.workedHours += hours;
            st.delayMinutes += delay;
            if (hours > 0) st.shiftCount++;
          }
        }
      }

      if (dayHasAttended) {
        attendedDays++;
      } else if (isElapsed && !isEffectiveHoliday) {
        absentDays++;
      }
    }

    final int totalWorkDaysInRange = (totalDays - totalHolidays) > 0 ? (totalDays - totalHolidays) : 0;
    final int elapsedWorkDays = (elapsedCalendarDays - elapsedHolidayDays) > 0
        ? (elapsedCalendarDays - elapsedHolidayDays)
        : 0;

    // Expected hours calculation based on elapsed work days
    final double totalExpectedHours = elapsedWorkDays * settings.targetDailyHours;

    final double rateHours = totalExpectedHours > 0
        ? ((totalWorkedHours / totalExpectedHours) * 100).clamp(0.0, 100.0)
        : 0.0;

    final double rateDays = elapsedWorkDays > 0
        ? ((attendedDays / elapsedWorkDays) * 100).clamp(0.0, 100.0)
        : 0.0;

    final hasAnyData = totalWorkedHours > 0 || attendedDays > 0;

    return AttendanceSummary(
      fromDate: start,
      toDate: end,
      totalCalendarDays: totalDays,
      elapsedCalendarDays: elapsedCalendarDays,
      holidayDays: totalHolidays,
      elapsedWorkDays: elapsedWorkDays,
      totalWorkDaysInRange: totalWorkDaysInRange,
      attendedDays: attendedDays,
      absentDays: absentDays,
      totalWorkedHours: totalWorkedHours,
      totalExpectedHours: totalExpectedHours,
      totalDelayMinutes: totalDelayMinutes,
      attendanceRateHours: rateHours,
      attendanceRateDays: rateDays,
      supermarketStats: smStatsMap.values.where((s) => s.shiftCount > 0 || s.workedHours > 0).toList(),
      periodRecords: periodRecords,
      hasAnyData: hasAnyData,
    );
  }
}
