import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/solo/solo_store.dart';
import '../main.dart';
import '../pixel/pixel.dart';
import '../providers/career_controller.dart';
import '../providers/database_provider.dart';
import '../providers/usage_limits.dart' show sharedPrefsProvider;
import '../audio/game_audio.dart';

/// Kalıcı aç/kapa ayarı. Seçilmediyse null (varsayılan kullanılır).
class BoolSetting extends Notifier<bool?> {
  final String key;
  BoolSetting(this.key);
  @override
  bool? build() => ref.watch(sharedPrefsProvider).getBool(key);
  Future<void> set(bool v) async {
    state = v;
    await ref.read(sharedPrefsProvider).setBool(key, v);
  }
}

final simpleTextProvider =
    NotifierProvider<BoolSetting, bool?>(() => BoolSetting('simpleText'));
final calmLightsProvider =
    NotifierProvider<BoolSetting, bool?>(() => BoolSetting('calmLights'));

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bu iki ayar MyApp'te PixelSettings'e yazılır; burada yalnızca izlenir.
    ref.watch(simpleTextProvider);
    ref.watch(calmLightsProvider);
    final u = pixelUnit(context);
    return Scaffold(
      body: PixelBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 280 * u),
              child: ListView(
                padding: EdgeInsets.all(8 * u),
                children: [
                  Row(children: [
                    SizedBox(
                      width: 34 * u,
                      child: Tooltip(
                        message: 'Geri',
                        child: PixelButton(
                            label: '',
                            glyph: PixelGlyph.back,
                            onTap: () => Navigator.of(context).pop()),
                      ),
                    ),
                    SizedBox(width: 10 * u),
                    const Expanded(
                        child: PixelText('Ayarlar',
                            scale: 2,
                            color: Colors.white,
                            shadow: Color(0xFFB81F86))),
                  ]),
                  SizedBox(height: 10 * u),
                  PixelPanel(
                    child: Column(children: [
                      PixelSwitchRow(
                        glyph: PixelGlyph.note,
                        title: 'Müzik',
                        subtitle: 'Menü, ajans ve konser müziği',
                        value: ref.watch(musicEnabledProvider),
                        onChanged: (v) {
                          ref.read(musicEnabledProvider.notifier).state = v;
                          GameAudio.I.setMusicOn(v);
                          ref
                              .read(sharedPrefsProvider)
                              .setBool('musicEnabled', v);
                        },
                      ),
                      PixelSwitchRow(
                        glyph: PixelGlyph.sound,
                        title: 'Efekt sesleri',
                        subtitle: 'Dokunuş ve kutlama sesleri',
                        value: ref.watch(soundEnabledProvider),
                        onChanged: (v) {
                          ref.read(soundEnabledProvider.notifier).state = v;
                          GameAudio.effectsOn = v;
                          ref
                              .read(sharedPrefsProvider)
                              .setBool('soundEnabled', v);
                        },
                      ),
                      PixelSwitchRow(
                        glyph: PixelGlyph.text,
                        title: 'Sade yazı',
                        subtitle: 'Piksel yazı yerine daha kolay okunan yazı',
                        value: PixelSettings.simpleText,
                        onChanged: ref.read(simpleTextProvider.notifier).set,
                      ),
                      PixelSwitchRow(
                        glyph: PixelGlyph.light,
                        title: 'Sakin ışıklar',
                        subtitle: 'Yanıp sönen ışıkları kapatır',
                        value: PixelSettings.calmLights,
                        onChanged: ref.read(calmLightsProvider.notifier).set,
                      ),
                    ]),
                  ),
                  SizedBox(height: 8 * u),
                  PixelPanel(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const PixelText(
                              'Bütün kariyerler, üyeler ve geçmiş silinir. Geri alınamaz.',
                              color: Px.textSoft),
                          SizedBox(height: 6 * u),
                          PixelButton(
                              label: 'Tüm Veriyi Sıfırla',
                              glyph: PixelGlyph.trash,
                              ramp: Px.red,
                              onTap: () => _confirmReset(context, ref)),
                        ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final u = pixelUnit(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => Dialog(
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
        elevation: 0,
        insetPadding: EdgeInsets.all(12 * u),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 240 * u),
          child: PixelPanel(
            ramp: Px.red,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PixelText('Emin misin?', scale: 2),
                  SizedBox(height: 6 * u),
                  const PixelText(
                      'Bütün oyun verisi kalıcı olarak silinecek. Bu işlem geri alınamaz.'),
                  SizedBox(height: 10 * u),
                  Row(children: [
                    Expanded(
                        child: PixelButton(
                            label: 'Vazgeç',
                            ramp: Px.lilac,
                            onTap: () => Navigator.pop(dctx, false))),
                    SizedBox(width: 6 * u),
                    Expanded(
                        child: PixelButton(
                            label: 'Sıfırla',
                            ramp: Px.red,
                            onTap: () => Navigator.pop(dctx, true))),
                  ]),
                ]),
          ),
        ),
      ),
    );
    if (ok != true) return;
    await ref.read(databaseProvider).resetAllData();
    await SoloStore(ref.read(sharedPrefsProvider)).clear();
    ref.invalidate(soloSaveProvider);
    ref.read(inGameProvider.notifier).state = false;
    ref.invalidate(activeCareerProvider);
    ref.invalidate(careerHistoryProvider);
    ref.invalidate(traineeCampProvider);
    ref.invalidate(myInventoryProvider);
    ref.invalidate(walletProvider);
    if (context.mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Tüm veri sıfırlandı.')));
    }
  }
}
