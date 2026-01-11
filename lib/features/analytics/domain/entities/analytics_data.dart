class ClipTypeStat {
  final String type;
  final int count;
  final double percentage; // 0-100

  const ClipTypeStat({
    required this.type,
    required this.count,
    required this.percentage,
  });
}

class DailyActivityStat {
  final DateTime date;
  final int count;

  const DailyActivityStat({
    required this.date,
    required this.count,
  });
}

class AnalyticsOverview {
  final int totalClips;
  final int pinnedClips;
  final String mostFrequentType;
  final List<ClipTypeStat> typeStats;
  final List<DailyActivityStat> activityStats;

  const AnalyticsOverview({
    required this.totalClips,
    required this.pinnedClips,
    required this.mostFrequentType,
    required this.typeStats,
    required this.activityStats,
  });
}
