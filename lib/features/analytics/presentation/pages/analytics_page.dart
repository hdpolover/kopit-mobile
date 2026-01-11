import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../domain/entities/analytics_data.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_event.dart';
import '../bloc/analytics_state.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AnalyticsBloc>()..add(LoadAnalytics()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Analytics'),
        ),
        body: BlocBuilder<AnalyticsBloc, AnalyticsState>(
          builder: (context, state) {
            if (state is AnalyticsLoading) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is AnalyticsError) {
              return Center(child: Text("Error: ${state.message}"));
            } else if (state is AnalyticsLoaded) {
              return _buildDashboard(context, state.overview);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, AnalyticsOverview data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats Row
          Row(
            children: [
              _StatCard(title: 'Total Clips', value: '${data.totalClips}', icon: Icons.copy),
              const SizedBox(width: 12),
              _StatCard(title: 'Pinned', value: '${data.pinnedClips}', icon: Icons.push_pin, color: Colors.orange),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            'Activity (Last 7 Days)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _ActivityChart(data.activityStats),
          
          const SizedBox(height: 24),
          const Text(
            'Content Breakdown',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Most frequent: ${data.mostFrequentType.toUpperCase()}',
            style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          _TypePieChart(data.typeStats),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.icon, this.color = Colors.blue});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
             BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
          ]
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _ActivityChart extends StatelessWidget {
  final List<DailyActivityStat> stats;
  const _ActivityChart(this.stats);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (stats.map((e) => e.count).fold<int>(0, (p, c) => c > p ? c : p) + 2).toDouble(),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < stats.length) {
                    final date = stats[index].date;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        "${date.day}/${date.month}",
                        style: const TextStyle(fontSize: 10),
                      ),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: stats.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: e.value.count.toDouble(),
                  color: Colors.blueAccent,
                  width: 14,
                  borderRadius: BorderRadius.circular(4),
                )
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _TypePieChart extends StatelessWidget {
  final List<ClipTypeStat> stats;
  const _TypePieChart(this.stats);

  @override
  Widget build(BuildContext context) {
    if (stats.isEmpty) return const SizedBox();

    return Row(
      children: [
        SizedBox(
          height: 150,
          width: 150,
          child: PieChart(
            PieChartData(
              sections: stats.map((e) {
                return PieChartSectionData(
                  value: e.percentage,
                  title: '${e.percentage.toStringAsFixed(0)}%',
                  color: _getColor(e.type),
                  radius: 50,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
              sectionsSpace: 2,
              centerSpaceRadius: 30,
            ),
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: stats.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(width: 12, height: 12, color: _getColor(e.type), margin: const EdgeInsets.only(right: 8)),
                  Expanded(child: Text('${e.type.toUpperCase()} (${e.count})', style: const TextStyle(fontSize: 12))),
                ],
              ),
            )).toList(),
          ),
        )
      ],
    );
  }

  Color _getColor(String type) {
    switch (type.toLowerCase()) {
      case 'url': return Colors.blue;
      case 'text': return Colors.grey;
      case 'email': return Colors.green;
      case 'phone': return Colors.teal;
      case 'code': return Colors.purple;
      case 'color': return Colors.pink;
      case 'date': return Colors.orange;
      default: return Colors.indigo;
    }
  }
}
