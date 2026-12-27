import 'dart:async';
import 'package:flutter/material.dart';

const _art = AssetImage('assets/splash.webp');

class Splash extends StatefulWidget {
  const Splash({super.key, required this.next});
  final Widget next;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 4300), open);
  }

  void open() {
    timer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, a, b) => widget.next,
      transitionsBuilder: (_, a, b, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF07080C),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: Stack(fit: StackFit.expand, children: [
            // Fill portrait windows; show the whole frame in wide ones so the title is never cut.
            LayoutBuilder(
                builder: (_, box) => Image(
                    image: _art,
                    fit: box.maxWidth / box.maxHeight < 0.82 ? BoxFit.cover : BoxFit.contain)),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 32,
              child: Text('Clique para pular',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white54)),
            ),
          ]),
        ),
      );
}
