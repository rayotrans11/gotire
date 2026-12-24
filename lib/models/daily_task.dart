enum DailyTaskId {
  watchVideos,
  totalDistance,
  buyUpgrades,
  mergeTires,
  playTime,
  smashObstacles,
}

class DailyTaskDef {
  final DailyTaskId id;
  final String title;
  final int goal;
  final int apReward;
  final int gemReward;
  final String unitSuffix;

  const DailyTaskDef({
    required this.id,
    required this.title,
    required this.goal,
    required this.apReward,
    required this.gemReward,
    this.unitSuffix = '',
  });

  static const List<DailyTaskDef> all = <DailyTaskDef>[
    DailyTaskDef(
      id: DailyTaskId.watchVideos,
      title: 'WATCH VIDEO',
      goal: 5,
      apReward: 10,
      gemReward: 20,
    ),
    DailyTaskDef(
      id: DailyTaskId.totalDistance,
      title: 'TOTAL DISTANCE',
      goal: 1000,
      apReward: 20,
      gemReward: 20,
      unitSuffix: 'm',
    ),
    DailyTaskDef(
      id: DailyTaskId.buyUpgrades,
      title: 'BUY UPGRADES',
      goal: 10,
      apReward: 20,
      gemReward: 20,
    ),
    DailyTaskDef(
      id: DailyTaskId.mergeTires,
      title: 'MERGE TIRES',
      goal: 3,
      apReward: 20,
      gemReward: 20,
    ),
    DailyTaskDef(
      id: DailyTaskId.playTime,
      title: 'PLAY TIME',
      goal: 1800,
      apReward: 20,
      gemReward: 20,
      unitSuffix: 's',
    ),
    DailyTaskDef(
      id: DailyTaskId.smashObstacles,
      title: 'SMASH OBSTACLES',
      goal: 50,
      apReward: 10,
      gemReward: 20,
    ),
  ];

  static DailyTaskDef byId(DailyTaskId id) {
    return all.firstWhere((d) => d.id == id);
  }
}

class DailyProgress {
  String dateKey;
  Map<String, int> progress;
  List<String> claimedTasks;
  List<int> claimedChests;
  int ap;

  DailyProgress({
    required this.dateKey,
    Map<String, int>? progress,
    List<String>? claimedTasks,
    List<int>? claimedChests,
    this.ap = 0,
  })  : progress = progress ?? <String, int>{},
        claimedTasks = claimedTasks ?? <String>[],
        claimedChests = claimedChests ?? <int>[];

  factory DailyProgress.fresh(String dateKey) {
    return DailyProgress(dateKey: dateKey);
  }

  int getProgress(DailyTaskId id) => progress[id.name] ?? 0;

  void setProgress(DailyTaskId id, int value) {
    progress[id.name] = value < 0 ? 0 : value;
  }

  void addProgress(DailyTaskId id, int delta) {
    if (delta <= 0) return;
    progress[id.name] = (progress[id.name] ?? 0) + delta;
  }

  bool isClaimed(DailyTaskId id) => claimedTasks.contains(id.name);

  bool isReady(DailyTaskId id) {
    final def = DailyTaskDef.byId(id);
    return !isClaimed(id) && getProgress(id) >= def.goal;
  }

  bool isChestClaimed(int threshold) => claimedChests.contains(threshold);

  bool isChestReady(int threshold) =>
      !isChestClaimed(threshold) && ap >= threshold;

  bool get hasAnyClaimable {
    for (final def in DailyTaskDef.all) {
      if (isReady(def.id)) return true;
    }
    for (final t in const [25, 50, 75, 100]) {
      if (isChestReady(t)) return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'progress': progress,
        'claimedTasks': claimedTasks,
        'claimedChests': claimedChests,
        'ap': ap,
      };

  factory DailyProgress.fromJson(Map<String, dynamic> json, String fallbackDate) {
    final rawProgress = json['progress'];
    final progressMap = <String, int>{};
    if (rawProgress is Map) {
      for (final entry in rawProgress.entries) {
        final v = entry.value;
        if (entry.key is String && v is num) {
          progressMap[entry.key as String] = v.toInt();
        }
      }
    }

    final claimedTasksList = <String>[];
    final rawTasks = json['claimedTasks'];
    if (rawTasks is List) {
      for (final item in rawTasks) {
        if (item is String) claimedTasksList.add(item);
      }
    }

    final claimedChestsList = <int>[];
    final rawChests = json['claimedChests'];
    if (rawChests is List) {
      for (final item in rawChests) {
        if (item is num) claimedChestsList.add(item.toInt());
      }
    }

    return DailyProgress(
      dateKey: json['dateKey'] is String ? json['dateKey'] as String : fallbackDate,
      progress: progressMap,
      claimedTasks: claimedTasksList,
      claimedChests: claimedChestsList,
      ap: json['ap'] is num ? (json['ap'] as num).toInt().clamp(0, 100) : 0,
    );
  }
}
