import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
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
          centerTitle: true,
          forceMaterialTransparency: true,
        ),
        body: BlocBuilder<AnalyticsBloc, AnalyticsState>(
          builder: (context, state) {
            if (state is AnalyticsLoading) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is AnalyticsError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text("Error: ${state.message}"),
                  ],
                ),
              );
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
    final colorScheme = Theme.of(context).colorScheme;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Overview Cards
          Row(
            children: [
              _StatCard(
                title: 'Total Clips', 
                value: '${data.totalClips}', 
                icon: Icons.copy_all_rounded,
                color: colorScheme.primary,
                backgroundColor: colorScheme.primaryContainer,
                onColor: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              _StatCard(
                title: 'Pinned Items', 
                value: '${data.pinnedClips}', 
                icon: Icons.push_pin_rounded,
                color: colorScheme.tertiary,
                backgroundColor: colorScheme.tertiaryContainer,
                onColor: colorScheme.onTertiaryContainer,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 2. Activity Chart Section
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       Text(
                        'Weekly Activity',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Icon(Icons.bar_chart_rounded, size: 20, color: colorScheme.onSurfaceVariant),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _ActivityChart(data.activityStats),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),

          // 3. Content Breakdown Section
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       Text(
                        'Content Types',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Icon(Icons.pie_chart_outline_rounded, size: 20, color: colorScheme.onSurfaceVariant),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (data.mostFrequentType.isNotEmpty)
                    Text(
                      'Mostly copying ${data.mostFrequentType.toUpperCase()}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: 24),
                  _TypePieChart(data.typeStats),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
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
  final Color backgroundColor;
  final Color onColor;

  const _StatCard({
    required this.title, 
    required this.value, 
    required this.icon, 
    required this.color,
    required this.backgroundColor,
    required this.onColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              value, 
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: onColor,
              )
            ),
            const SizedBox(height: 4),
            Text(
              title, 
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: onColor.withValues(alpha: 0.8),
              )
            ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final maxCount = stats.fold<int>(0, (p, c) => c.count > p ? c.count : p);
    
    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (maxCount + (maxCount * 0.2)).toDouble(), // Add 20% breathing room
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < stats.length) {
                    final date = stats[index].date;
                    // Show day name for better context
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        DateFormat('E').format(date), // Mon, Tue...
                        style: TextStyle(
                          fontSize: 12, 
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true, 
            drawVerticalLine: false,
            horizontalInterval: (maxCount / 3).clamp(1.0, 999.0).toDouble(), // 3 Grid lines max
            getDrawingHorizontalLine: (_) => FlLine(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
          ),
          barGroups: stats.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: e.value.count.toDouble(),
                  color: colorScheme.primary,
                  width: 16,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: (maxCount + (maxCount * 0.2)).toDouble(),
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  ),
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
    if (stats.isEmpty) {
      return const Center(child: Text("No data yet"));
    }
    
    // Sort logic to make chart look better (descending)
    final sortedStats = List<ClipTypeStat>.from(stats)..sort((a,b) => b.count.compareTo(a.count));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          height: 160,
          width: 160,
          child: PieChart(
            PieChartData(
              sections: sortedStats.asMap().entries.map((e) {
                 final isLarge = e.key == 0; // Highlight largest
                 final color = _getColor(context, e.value.type, e.key);
                 
                return PieChartSectionData(
                  value: e.value.percentage,
                  title: e.value.percentage > 5 ? '${e.value.percentage.toInt()}%' : '',
                  color: color,
                  radius: isLarge ? 55 : 45,
                  titleStyle: TextStyle(
                    fontSize: 11, 
                    fontWeight: FontWeight.bold, 
                    color: ThemeData.estimateBrightnessForColor(color) == Brightness.dark 
                        ? Colors.white 
                        : Colors.black87
                  ),
                );
              }).toList(),
              sectionsSpace: 2,
              centerSpaceRadius: 30,
            ),
          ),
        ),
        const SizedBox(width: 32),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: sortedStats.map((e) {
              final index = sortedStats.indexOf(e);
               return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10, 
                      height: 10, 
                      decoration: BoxDecoration(
                        color: _getColor(context, e.type, index),
                        shape: BoxShape.circle,
                      ),
                      margin: const EdgeInsets.only(right: 12),
                    ),
                    Expanded(
                      child: Text(
                        e.type.toUpperCase(), 
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                        )
                      )
                    ),
                    Text(
                      '${e.count}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        )
      ],
    );
  }

  Color _getColor(BuildContext context, String type, int index) {
    // Dynamic palette based on M3 colors
    final colors = [
      Theme.of(context).colorScheme.primary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.tertiary,
      Theme.of(context).colorScheme.error,
      Theme.of(context).colorScheme.primaryContainer,
      Theme.of(context).colorScheme.secondaryContainer,
    ];
    
    // Use consistent coloring if specific types known, otherwise fallback to indexed
    switch (type.toLowerCase()) {
      case 'url': return Theme.of(context).colorScheme.primary;
      case 'text': return Theme.of(context).colorScheme.secondary;
      case 'email': return Colors.green[600]!;
      case 'phone': return Colors.orange[600]!;
      default: return colors[index % colors.length];
    }
  }
}
