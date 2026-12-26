import '../providers/usage_limits.dart' show sharedPrefsProvider;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/solo/solo_game.dart';
import '../main.dart';
import '../pixel/pixel.dart';
import '../providers/career_controller.dart';
import 'app_info.dart';
import 'settings_screen.dart';

class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final career = ref.watch(activeCareerProvider).value;
    final solo = ref.watch(soloSaveProvider);
    final u = pixelUnit(context);
    // Son oynanan mod; o kayıt yoksa öteki.
    final manager = career == null
        ? null
        : (career.agencyName, () => enterManager(ref));
    final idol = solo == null
        ? null
        : (
            '${solo.name}, ${SoloGame(solo).dateLabel}',
            () {
              openSolo(context, ref);
            }
          );
    final last = ref.read(sharedPrefsProvider).getString('lastMode') == 'idol'
        ? idol ?? manager
        : manager ?? idol;
    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    Widget pair(Widget a, Widget b) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            SizedBox(width: 6 * u),
            Expanded(child: b),
          ]),
        );

    return Scaffold(
      body: PixelBackdrop(
        asset: 'assets/pixel/sahne.png',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 260 * u),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 14 * u, vertical: 8 * u),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(children: [
                            const PixelImage('assets/pixel/logo.png', 208, 72,
                                label: 'Girlband Simulator'),
                            SizedBox(height: 10 * u),
                            const PixelImage('assets/pixel/grup.png', 212, 92),
                          ]),
                          SizedBox(height: 16 * u),
                          Column(children: [
                            if (last != null) ...[
                              PixelButton(
                                label: 'Devam Et: ${last.$1}',
                                glyph: PixelGlyph.play,
                                onTap: last.$2,
                              ),
                              SizedBox(height: 6 * u),
                            ],
                            PixelButton(
                              label: 'Kariyer',
                              glyph: PixelGlyph.star,
                              ramp: last == null ? Px.pink : Px.blue,
                              onTap: () => open(const CareerModeScreen()),
                            ),
                            SizedBox(height: 6 * u),
                            PixelButton(
                                label: 'Kariyer Geçmişi',
                                glyph: PixelGlyph.clock,
                                ramp: Px.lilac,
                                onTap: () => open(const CareerHistoryScreen())),
                            SizedBox(height: 6 * u),
                            pair(
                              PixelButton(
                                  label: 'Nasıl Oynanır?',
                                  glyph: PixelGlyph.help,
                                  stacked: true,
                                  ramp: Px.lilac,
                                  onTap: () => open(const HowToPlayScreen())),
                              PixelButton(
                                  label: 'Ayarlar',
                                  glyph: PixelGlyph.gear,
                                  stacked: true,
                                  ramp: Px.lilac,
                                  onTap: () => open(const SettingsScreen())),
                            ),
                          ]),
                          SizedBox(height: 10 * u),
                          const PixelText('v$appVersion',
                              color: Color(0xFFE2C8F8)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
