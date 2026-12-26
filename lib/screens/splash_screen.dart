import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart' show RootScreen;
import '../pixel/pixel.dart';

/// Açılış: tabela + grup + dolan LED çubuğu.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _steps = 12;
  int _step = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 150), (t) {
      if (_step < _steps) {
        setState(() => _step++);
        return;
      }
      t.cancel();
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const RootScreen()));
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Scaffold(
      body: PixelBackdrop(
        asset: 'assets/pixel/sahne.png',
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const PixelImage('assets/pixel/logo.png', 208, 72,
                  label: 'Girlband Simulator'),
              SizedBox(height: 14 * u),
              const PixelImage('assets/pixel/grup.png', 212, 92),
              SizedBox(height: 18 * u),
              ExcludeSemantics(
                child: Container(
                  color: Px.ink,
                  padding: EdgeInsets.all(2 * u),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < _steps; i++)
                      Container(
                          width: 8 * u,
                          height: 8 * u,
                          margin: EdgeInsets.all(u),
                          color: i >= _step
                              ? const Color(0xFF2C1560)
                              : [Px.pink[2], Px.lilac[3], Px.blue[3]][i ~/ 4]),
                  ]),
                ),
              ),
              SizedBox(height: 8 * u),
              const PixelText('Sahne ışıkları yanıyor...', color: Colors.white),
            ]),
          ),
        ),
      ),
    );
  }
}
