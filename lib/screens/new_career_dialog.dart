import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/game_logic/career_slots.dart';
import '../domain/solo/solo_store.dart';
import '../main.dart';
import '../pixel/pixel.dart';
import '../providers/career_controller.dart';
import '../providers/database_provider.dart';
import '../providers/usage_limits.dart' show sharedPrefsProvider;

const _difficulties = [
  (label: 'Kolay', budget: 50000, key: 'easy', ramp: Px.blue),
  (label: 'Orta', budget: 20000, key: 'medium', ramp: Px.lilac),
  (label: 'Zor', budget: 10000, key: 'hard', ramp: Px.red),
];

/// Ajans adı + zorluk sorar, onaylanırsa [slot] yerinde kariyeri başlatır.
/// Vazgeçilirse false döner.
Future<bool> newCareerFlow(BuildContext context, WidgetRef ref,
    {required int slot}) async {
  final picked = await showDialog<({String name, int diff})>(
      context: context, builder: (_) => const _NewCareerDialog());
  if (picked == null || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final d = _difficulties[picked.diff];
  final prefs = ref.read(sharedPrefsProvider);
  await CareerSlots(ref.read(databaseProvider), prefs).start(slot,
      agencyName: picked.name, budget: d.budget, difficulty: d.key);
  ref.invalidate(activeCareerProvider);
  await ref.read(activeCareerProvider.future);
  // Aday modunda debüt eden karakter bu kariyerin seçmelerine de girer.
  final id = ref.read(activeCareerProvider).value?.id;
  final star = id == null
      ? null
      : await SoloStore(ref.read(sharedPrefsProvider))
          .joinAuditions(ref.read(databaseProvider), id);
  if (star != null) {
    messenger.showSnackBar(SnackBar(
        content: Text('$star, İdol Kariyeri\'nden seçmelerine katıldı!')));
  }
  ref.invalidate(traineeCampProvider);
  ref.invalidate(myInventoryProvider);
  ref.invalidate(walletProvider);
  ref.invalidate(coachPoolProvider);
  ref.invalidate(groupDashboardProvider);
  ref.invalidate(hasActiveGroupProvider);
  ref.invalidate(careerHistoryProvider);
  ref.read(lastTipAbsWeekProvider.notifier).state = -99;
  enterManager(ref);
  return true;
}

class _NewCareerDialog extends StatefulWidget {
  const _NewCareerDialog();
  @override
  State<_NewCareerDialog> createState() => _NewCareerDialogState();
}

class _NewCareerDialogState extends State<_NewCareerDialog> {
  final _name = TextEditingController(text: 'Yıldız Ajans');
  int _diff = 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Px.ink, width: u));
    return Dialog(
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      elevation: 0,
      insetPadding: EdgeInsets.all(12 * u),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 240 * u),
        child: PixelPanel(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PixelText('Yeni Kariyer', scale: 2, maxLines: 1),
                SizedBox(height: 8 * u),
                const PixelText('Ajansının adı'),
                SizedBox(height: 3 * u),
                TextField(
                  controller: _name,
                  maxLength: 24,
                  style: PixelText.style(context),
                  cursorColor: Px.pink[2],
                  decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      counterStyle:
                          PixelText.style(context, color: Px.textSoft),
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                          borderSide:
                              BorderSide(color: Px.pink[2], width: 2 * u))),
                ),
                const PixelText('Zorluk (başlangıç bütçesi)'),
                SizedBox(height: 4 * u),
                for (final (i, d) in _difficulties.indexed) ...[
                  Semantics(
                    selected: _diff == i,
                    child: PixelButton(
                      label: '${d.label}: ${d.budget ~/ 1000}.000₺',
                      glyph: _diff == i ? PixelGlyph.check : null,
                      ramp: _diff == i ? d.ramp : Px.grey,
                      onTap: () => setState(() => _diff = i),
                    ),
                  ),
                  SizedBox(height: 4 * u),
                ],
                SizedBox(height: 8 * u),
                Row(children: [
                  Expanded(
                      child: PixelButton(
                          label: 'Vazgeç',
                          ramp: Px.lilac,
                          onTap: () => Navigator.pop(context))),
                  SizedBox(width: 6 * u),
                  Expanded(
                      child: PixelButton(
                          label: 'Başla',
                          onTap: () => Navigator.pop(
                              context, (name: _name.text, diff: _diff)))),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
