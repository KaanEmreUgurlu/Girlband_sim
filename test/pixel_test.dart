import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/game_logic/character_generator.dart';
import 'package:girlband_sim/pixel/pixel.dart';
import 'package:girlband_sim/screens/app_info.dart';

void main() {
  testWidgets('sanat pikseli her ekranda tam sayı fiziksel piksel', (t) async {
    addTearDown(t.view.reset);
    for (final (w, h, dpr) in [
      (1080.0, 2400.0, 3.0),
      (720.0, 1280.0, 2.0),
      (1440.0, 3120.0, 3.5),
      (1600.0, 2560.0, 2.0),
      (200.0, 300.0, 1.0),
    ]) {
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = dpr;
      late double u;
      await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
        u = pixelUnit(c);
        return const SizedBox();
      })));
      final phys = u * dpr;
      expect(phys, closeTo(phys.roundToDouble(), 1e-9));
      expect(phys, greaterThanOrEqualTo(1));
      if (w >= 240) expect(w / phys, inInclusiveRange(240, 360));
    }
  });

  test('karakter kimliği: eski ve bozuk değerler çökertmez', () {
    expect(portraitId('assets/idols/1.png'), 1);
    expect(portraitId('assets/idols/60.png'), 60);
    for (final bad in [
      null,
      '',
      'assets/idols/0.png',
      'assets/idols/61.png',
      'assets/idols/x.png',
      '/data/foto.png',
      'assets/idols/99999999999999999999.png'
    ]) {
      expect(portraitId(bad), isNull, reason: '$bad');
    }
  });

  test('yüz ifadesi moral ve yorgunluğu izler', () {
    expect(moodOf(70, 20), Mood.normal);
    expect(moodOf(90, 20), Mood.happy);
    expect(moodOf(90, 80), Mood.tired);
    expect(moodOf(30, 10), Mood.angry);
    expect(moodOf(5, 10), Mood.sad);
  });

  test('her karakterin görseli var', () {
    expect(idolImageCount, portraitCount);
    for (var i = 1; i <= portraitCount; i++) {
      expect(File('assets/portraits/$i.png').existsSync(), isTrue);
    }
  });

  test('menüdeki sürüm pubspec ile aynı', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'));
  });
}
