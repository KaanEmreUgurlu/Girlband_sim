// Öğrenci No: 202313171033
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/database/app_database.dart';
import '../domain/game_logic/game_clock.dart';
import '../domain/game_logic/training_manager.dart';

final activeCareerProvider =
    AsyncNotifierProvider<CareerController, PlayerCareer?>(() {
  return CareerController();
});

class CareerController extends AsyncNotifier<PlayerCareer?> {
  @override
  Future<PlayerCareer?> build() async {
    return await ref.read(gameClockProvider).getActiveCareer();
  }

  bool _advancing = false;

  /// Hafta şu an işleniyor mu? (çift dokunma koruması)
  bool get isAdvancing => _advancing;

  /// Bir hafta ilerletir ve raporu döndürür (UI bildirimi için).
  /// Zaten ilerliyorsa null döner; aynı hafta iki kez işlenmez.
  Future<TrainingReport?> nextWeek() async {
    final currentCareer = state.value;
    if (currentCareer == null || _advancing) return null;
    _advancing = true;
    try {
      final gameClock = ref.read(gameClockProvider);
      final report = await gameClock.advanceWeek(currentCareer);
      state = AsyncValue.data(await gameClock.getActiveCareer());
      return report;
    } finally {
      _advancing = false;
    }
  }
}
