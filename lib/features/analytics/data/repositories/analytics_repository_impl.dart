import 'package:injectable/injectable.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/repositories/analytics_repository.dart';
import 'package:drift/drift.dart';

@LazySingleton(as: AnalyticsRepository)
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AppDatabase _db;

  AnalyticsRepositoryImpl(this._db);

  @override
  Future<AnalyticsOverview> getOverview() async {
    // 1. Total & Pinned
    final totalResult = await _db.customSelect(
      'SELECT COUNT(*) as count FROM clipboard_clips'
    ).getSingle();
    final total = totalResult.read<int>('count');

    final pinnedResult = await _db.customSelect(
      'SELECT COUNT(*) as count FROM clipboard_clips WHERE is_pinned = 1'
    ).getSingle();
    final pinned = pinnedResult.read<int>('count');

    // 2. Type Stats
    // Group by type
    final typeResults = await _db.customSelect(
      'SELECT type, COUNT(*) as count FROM clipboard_clips GROUP BY type ORDER BY count DESC'
    ).get();

    final List<ClipTypeStat> typeStats = [];
    String mostFrequent = 'None';
    
    if (typeResults.isNotEmpty) {
      mostFrequent = typeResults.first.read<String>('type');
      for (final row in typeResults) {
        final count = row.read<int>('count');
        typeStats.add(ClipTypeStat(
          type: row.read<String>('type'),
          count: count,
          percentage: total > 0 ? (count / total) * 100 : 0,
        ));
      }
    }

    // 3. Daily Activity (Last 7 days)
    // Note: Drift uses integer seconds (usually) for DateTime if using standard config, 
    // but the `clipboard.drift` defined it as DATETIME. 
    // If it's stored as INT (unix epoch), we use strftime on unixepoch.
    // If it's stored as TEXT (ISO), we use strftime on text.
    // Let's assume INT (seconds) based on Repo check.
    
    final activityResults = await _db.customSelect(
      '''
      SELECT 
        strftime('%Y-%m-%d', datetime(created_at, 'unixepoch')) as day, 
        COUNT(*) as count 
      FROM clipboard_clips 
      WHERE created_at >= strftime('%s', 'now', '-7 days')
      GROUP BY day 
      ORDER BY day ASC
      '''
    ).get();

    // Map results to a list of last 7 days (filling gaps with 0)
    final Map<String, int> dateMap = {};
    for (final row in activityResults) {
       // day might be null if created_at conversion failed, check helper
       final day = row.readNullable<String>('day');
       if (day != null) {
         dateMap[day] = row.read<int>('count');
       }
    }

    final List<DailyActivityStat> activityStats = [];
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final dateStr = "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
      activityStats.add(DailyActivityStat(
        date: d,
        count: dateMap[dateStr] ?? 0,
      ));
    }

    return AnalyticsOverview(
      totalClips: total,
      pinnedClips: pinned,
      mostFrequentType: mostFrequent,
      typeStats: typeStats,
      activityStats: activityStats,
    );
  }
}
