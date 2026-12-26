// Öğrenci No: 202313171033
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/database/app_database.dart';
import 'career_controller.dart';

/// main() içinde (ve testlerde) gerçek örnekle override edilir.
final sharedPrefsProvider = Provider<SharedPreferences>(
    (ref) => throw UnimplementedError('sharedPrefsProvider override edilmeli'));

/// Haftalık/aylık kullanım hakları.
enum UsageKind {
  elimination(weekly: false),
  adDeal(weekly: false),
  vacation(weekly: false),
  pr(weekly: true),
  practice(weekly: true);

  const UsageKind({required this.weekly});
  final bool weekly;
}

/// Bu dönem (hafta/ay) kaç hak kullanıldı. Kariyer başına kalıcıdır: uygulama
/// yeniden açılınca haklar geri gelmez; dönem değişince kendiliğinden sıfırlanır.
final usageProvider =
    NotifierProvider<UsageLimits, Map<UsageKind, int>>(UsageLimits.new);

class UsageLimits extends Notifier<Map<UsageKind, int>> {
  @override
  Map<UsageKind, int> build() {
    final career = ref.watch(activeCareerProvider).value;
    if (career == null) return const {};
    return {
      for (final k in UsageKind.values)
        if (_stored(career, k) case (final period, final count)
            when period == _period(career, k))
          k: count
    };
  }

  int _period(PlayerCareer c, UsageKind k) {
    final month = (c.currentYear - 1) * 12 + c.currentMonth;
    return k.weekly ? (month - 1) * 4 + c.currentWeek : month;
  }

  String _key(PlayerCareer c, UsageKind k) => 'usage_${c.id}_${k.name}';

  (int, int)? _stored(PlayerCareer c, UsageKind k) {
    final parts =
        ref.read(sharedPrefsProvider).getString(_key(c, k))?.split(':');
    if (parts == null || parts.length != 2) return null;
    final period = int.tryParse(parts[0]), count = int.tryParse(parts[1]);
    return period == null || count == null ? null : (period, count);
  }

  /// En son kullanıldığı dönem (hiç kullanılmadıysa null).
  int? lastPeriod(UsageKind k) {
    final career = ref.read(activeCareerProvider).value;
    return career == null ? null : _stored(career, k)?.$1;
  }

  /// Bir hak kullanır ve kaydeder.
  Future<void> use(UsageKind k) async {
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final count = (state[k] ?? 0) + 1;
    state = {...state, k: count};
    await ref
        .read(sharedPrefsProvider)
        .setString(_key(career, k), '${_period(career, k)}:$count');
  }
}
