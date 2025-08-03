import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mawela_security/components/format_date_time.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class IncidentDashboard extends StatefulWidget {
  final Stream<int> totalIncidents;
  final Stream<QuerySnapshot> todayIncidents;

  const IncidentDashboard({
    super.key,
    required this.totalIncidents,
    required this.todayIncidents,
  });

  @override
  State<IncidentDashboard> createState() => _IncidentDashboardState();
}

class _IncidentDashboardState extends State<IncidentDashboard> {
  FormatDateTime format = FormatDateTime();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StreamBuilder<int>(
          stream: widget.totalIncidents,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildStatRow(
              "Total Reported Incidents",
              snapshot.data ?? 0,
              colorScheme.onSurface,
            );
          },
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot>(
          stream: widget.todayIncidents,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final incidents = (snapshot.data?.docs ?? [])
                .where((doc) => (doc['removed'] ?? false) == false)
                .toList();
            DateTime today = DateTime.now();
            final todayRange = DateTimeRange(
              start: DateTime(today.year, today.month, today.day),
              end: DateTime(today.year, today.month, today.day, 23, 59, 59),
            );

            final filteredIncidents = incidents.where((doc) {
              DateTime date = DateTime.parse(doc['date']);
              return date.isAfter(todayRange.start) && date.isBefore(todayRange.end);
            }).toList();

            Map<String, int> typeCounts = {
              'Theft/Burglary': 0,
              'Hi-Jacking': 0,
              'Suspicious Activity': 0,
              'Land Invasion': 0,
            };

            for (var incident in incidents) {
              String type = incident['incidentType'];
              if (typeCounts.containsKey(type)) {
                typeCounts[type] = typeCounts[type]! + 1;
              }
            }

            final chartData = typeCounts.entries.map((e) {
              final color = _getColorForType(e.key);
              return {
                'label': e.key,
                'count': e.value,
                'color': color,
              };
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatRow(
                  "Today's Reported Incidents",
                  filteredIncidents.length,
                  colorScheme.onSurface,
                ),
                const SizedBox(height: 10),
                const Divider(),
                Text(
                  "Comprehensive Incident Breakdown",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: SizedBox(
                    height: 300,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: chartData.map((e) => e['count'] as int).reduce((a, b) => a > b ? a : b).toDouble() + 1,
                        barTouchData: BarTouchData(enabled: true),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) => Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              interval: 1,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                return SideTitleWidget(
                                  axisSide: meta.axisSide,
                                  child: Text(
                                    chartData[index]['label'] as String,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(chartData.length, (index) {
                          final entry = chartData[index];
                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: (entry['count'] as int).toDouble(),
                                color: entry['color'] as Color,
                                width: 18,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatRow(String label, int value, Color textColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            color: textColor,
          ),
        ),
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'Theft/Burglary':
        return const Color(0xFF1B5E20); // Dark green
      case 'Hi-Jacking':
        return const Color(0xFF388E3C); // Medium-dark green
      case 'Suspicious Activity':
        return const Color(0xFF66BB6A); // Soft green
      case 'Land Invasion':
        return const Color(0xFFA5D6A7); // Light green
      default:
        return const Color(0xFFC8E6C9); // Very light pastel green (fallback)
    }
  }
}