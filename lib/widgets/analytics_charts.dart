import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../services/analytics_engine.dart';

class AnalyticsChartsSection extends StatefulWidget {
  final AttendanceSummary summary;
  final AppSettings settings;

  const AnalyticsChartsSection({
    super.key,
    required this.summary,
    required this.settings,
  });

  @override
  State<AnalyticsChartsSection> createState() => _AnalyticsChartsSectionState();
}

class _AnalyticsChartsSectionState extends State<AnalyticsChartsSection> {
  int _selectedChartIndex = 0; // 0 = Bar, 1 = Donut, 2 = Line
  int _touchedPieIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSupermarketData = widget.summary.supermarketStats.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights_rounded, color: theme.colorScheme.primary, size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'الرسوم البيانية التحليلية',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Chart Type Selector
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('الساعات اليومية', style: TextStyle(fontSize: 11.5)),
                  icon: Icon(Icons.bar_chart_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('توزيع السوبرات', style: TextStyle(fontSize: 11.5)),
                  icon: Icon(Icons.donut_large_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text('مؤشر التأخير', style: TextStyle(fontSize: 11.5)),
                  icon: Icon(Icons.show_chart_rounded, size: 16),
                ),
              ],
              selected: {_selectedChartIndex},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  setState(() => _selectedChartIndex = set.first);
                }
              },
            ),
            const SizedBox(height: 18),

            if (_selectedChartIndex == 0) _buildDailyHoursBarChart(theme),
            if (_selectedChartIndex == 1)
              hasSupermarketData
                  ? _buildSupermarketDonutChart(theme)
                  : _buildEmptyChartPlaceholder(theme, 'لا توجد ساعات مسجلة على السوبرات لعرض التوزيع.'),
            if (_selectedChartIndex == 2) _buildDelayLineChart(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChartPlaceholder(ThemeData theme, String message) {
    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart_outlined, size: 42, color: theme.hintColor.withValues(alpha: 0.4)),
            const SizedBox(height: 8),
            Text(message, style: TextStyle(fontSize: 12.5, color: theme.hintColor), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyHoursBarChart(ThemeData theme) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Filter to elapsed or recorded days (up to last 14 days for clean readability)
    final relevantDays = widget.summary.periodRecords
        .where((r) => !r.date.isAfter(today) || r.hasAnyAttendance)
        .toList();

    if (relevantDays.isEmpty) {
      return _buildEmptyChartPlaceholder(theme, 'لا توجد أيام منقضية أو مسجلة بعد في هذا النطاق.');
    }

    final displayDays = relevantDays.length > 14
        ? relevantDays.sublist(relevantDays.length - 14)
        : relevantDays;

    final targetHours = widget.settings.targetDailyHours;
    double maxY = targetHours + 2;
    for (final r in displayDays) {
      if (r.totalWorkedHours + 1 > maxY) {
        maxY = r.totalWorkedHours + 1;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ساعات العمل اليومية (آخر ${displayDays.length} يوم منقضٍ) • المستهدف: ${targetHours.toStringAsFixed(1)} س',
          style: TextStyle(fontSize: 11.5, color: theme.hintColor),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 210,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final r = displayDays[group.x.toInt()];
                    return BarTooltipItem(
                      '${r.date.day}/${r.date.month}\n${rod.toY.toStringAsFixed(1)} ساعة',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (val, meta) => Text(
                      val.toInt().toString(),
                      style: TextStyle(fontSize: 10, color: theme.hintColor),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= displayDays.length) return const SizedBox.shrink();
                      final d = displayDays[idx].date;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${d.day}/${d.month}',
                          style: TextStyle(fontSize: 9.5, color: theme.hintColor),
                        ),
                      );
                    },
                  ),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 2,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: theme.dividerColor.withValues(alpha: 0.25),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  if (targetHours > 0)
                    HorizontalLine(
                      y: targetHours,
                      color: Colors.indigo.withValues(alpha: 0.6),
                      strokeWidth: 1.5,
                      dashArray: [5, 5],
                    ),
                ],
              ),
              barGroups: List.generate(displayDays.length, (i) {
                final r = displayDays[i];
                final isHol = r.isHolidayOverride || widget.settings.isHoliday(r.date);
                final hours = r.totalWorkedHours;

                Color barColor;
                if (isHol) {
                  barColor = Colors.orange.shade400;
                } else if (hours >= targetHours && hours > 0) {
                  barColor = Colors.teal;
                } else if (hours > 0) {
                  barColor = Colors.lightBlue;
                } else {
                  barColor = Colors.red.withValues(alpha: 0.4);
                }

                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: hours,
                      color: barColor,
                      width: displayDays.length > 10 ? 12 : 18,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupermarketDonutChart(ThemeData theme) {
    final stats = widget.summary.supermarketStats;
    final totalHours = widget.summary.totalWorkedHours;

    return Column(
      children: [
        SizedBox(
          height: 195,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        pieTouchResponse == null ||
                        pieTouchResponse.touchedSection == null) {
                      _touchedPieIndex = -1;
                      return;
                    }
                    _touchedPieIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              sectionsSpace: 3,
              centerSpaceRadius: 44,
              sections: List.generate(stats.length, (i) {
                final st = stats[i];
                final isTouched = i == _touchedPieIndex;
                final pct = totalHours > 0 ? (st.workedHours / totalHours) * 100 : 0.0;

                return PieChartSectionData(
                  color: Color(st.supermarket.colorValue),
                  value: st.workedHours > 0 ? st.workedHours : 0.1,
                  title: '${pct.toStringAsFixed(0)}%',
                  radius: isTouched ? 60 : 50,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: stats.map((st) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Color(st.supermarket.colorValue),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${st.supermarket.name} (${st.workedHours.toStringAsFixed(1)} س)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDelayLineChart(ThemeData theme) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final attendedDays = widget.summary.periodRecords
        .where((r) => (!r.date.isAfter(today) || r.hasAnyAttendance) && r.hasAnyAttendance)
        .toList();

    if (attendedDays.isEmpty) {
      return _buildEmptyChartPlaceholder(theme, 'سجّل حضورك لتظهر منحنيات الالتزام والتأخير اليومي.');
    }

    final displayDays = attendedDays.length > 14
        ? attendedDays.sublist(attendedDays.length - 14)
        : attendedDays;

    double maxDelay = 15;
    final spots = <FlSpot>[];

    for (int i = 0; i < displayDays.length; i++) {
      final r = displayDays[i];
      int dayDelay = 0;
      if (r.morningShift != null) {
        dayDelay += r.morningShift!.calculateDelayMinutes(widget.settings.morningOfficialStart);
      }
      if (r.eveningShift != null) {
        dayDelay += r.eveningShift!.calculateDelayMinutes(widget.settings.eveningOfficialStart);
      }
      if (dayDelay + 5 > maxDelay) maxDelay = (dayDelay + 5).toDouble();
      spots.add(FlSpot(i.toDouble(), dayDelay.toDouble()));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'مؤشر دقائق التأخير اليومي (كلما انخفض المنحنى كان الالتزام أفضل)',
          style: TextStyle(fontSize: 11.5, color: theme.hintColor),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxDelay,
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final r = displayDays[spot.x.toInt()];
                      return LineTooltipItem(
                        '${r.date.day}/${r.date.month}\nتأخير: ${spot.y.toInt()} دقيقة',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      );
                    }).toList();
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 34,
                    getTitlesWidget: (val, meta) => Text(
                      '${val.toInt()}د',
                      style: TextStyle(fontSize: 10, color: theme.hintColor),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= displayDays.length) return const SizedBox.shrink();
                      final d = displayDays[idx].date;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${d.day}/${d.month}',
                          style: TextStyle(fontSize: 9.5, color: theme.hintColor),
                        ),
                      );
                    },
                  ),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: theme.dividerColor.withValues(alpha: 0.25),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: Colors.deepOrange,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        Colors.deepOrange.withValues(alpha: 0.35),
                        Colors.deepOrange.withValues(alpha: 0.02),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
