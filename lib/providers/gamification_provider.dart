import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class GamificationState {
  final int xp;
  final int streakDays;
  final String lastCheckInDate;
  final List<String> achievements;

  int get level => (xp / 100).floor() + 1;
  double get levelProgress => (xp % 100) / 100.0;

  const GamificationState({
    this.xp = 0,
    this.streakDays = 0,
    this.lastCheckInDate = '',
    this.achievements = const [],
  });

  GamificationState copyWith({
    int? xp,
    int? streakDays,
    String? lastCheckInDate,
    List<String>? achievements,
  }) {
    return GamificationState(
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      lastCheckInDate: lastCheckInDate ?? this.lastCheckInDate,
      achievements: achievements ?? this.achievements,
    );
  }
}

class GamificationNotifier extends StateNotifier<GamificationState> {
  GamificationNotifier() : super(const GamificationState()) {
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final xp = prefs.getInt('gami_xp') ?? 0;
    final streak = prefs.getInt('gami_streak') ?? 0;
    final lastCheckIn = prefs.getString('gami_last_checkin') ?? '';
    final achievements = prefs.getStringList('gami_achievements') ?? [];

    state = GamificationState(
      xp: xp,
      streakDays: streak,
      lastCheckInDate: lastCheckIn,
      achievements: achievements,
    );

    _processDailyCheckIn();
  }

  Future<void> _processDailyCheckIn() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCheckInDate == today) return; // Already checked in today

    int newStreak = state.streakDays;
    
    if (state.lastCheckInDate.isNotEmpty) {
      final lastDate = DateTime.parse(state.lastCheckInDate);
      final diff = DateTime.now().difference(lastDate).inDays;
      if (diff == 1) {
        newStreak++; // Consecutive day
      } else if (diff > 1) {
        newStreak = 1; // Streak broken
      }
    } else {
      newStreak = 1; // First time
    }

    final newAchievements = List<String>.from(state.achievements);
    if (!newAchievements.contains('Early Bird') && DateTime.now().hour < 7) {
      newAchievements.add('Early Bird');
    }

    // Award XP for daily check-in (10 XP)
    final newXp = state.xp + 10;

    state = state.copyWith(
      streakDays: newStreak,
      lastCheckInDate: today,
      xp: newXp,
      achievements: newAchievements,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('gami_streak', newStreak);
    await prefs.setString('gami_last_checkin', today);
    await prefs.setInt('gami_xp', newXp);
    await prefs.setStringList('gami_achievements', newAchievements);
  }

  Future<void> awardXp(int amount, {String? achievementTrigger}) async {
    final newXp = state.xp + amount;
    final newAchievements = List<String>.from(state.achievements);

    if (achievementTrigger != null && !newAchievements.contains(achievementTrigger)) {
      newAchievements.add(achievementTrigger);
      await SharedPreferences.getInstance().then((prefs) => prefs.setStringList('gami_achievements', newAchievements));
    }

    state = state.copyWith(xp: newXp, achievements: newAchievements);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('gami_xp', newXp);
  }
}

final gamificationProvider = StateNotifierProvider<GamificationNotifier, GamificationState>((ref) {
  return GamificationNotifier();
});
