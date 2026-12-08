import 'dart:io';
import 'dart:ui' as ui;

import 'package:coded/interface.dart';
import 'package:coded/reactor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// flutter test tool/export_widget_art.dart, then python tool/pack_widget_art.py
void main() {
  testWidgets('Render the dashboard reveal for the Android launcher', (
    tester,
  ) async {
    for (final id in units.keys) {
      for (final milestone in [false, true]) {
        final key = GlobalKey();
        final frames = Directory(
          'build/widget_frames/$id${milestone ? '_milestone' : ''}',
        )..createSync(recursive: true);
        for (var i = 0; i <= 48; i++) {
          await tester.pumpWidget(
            Center(
              child: SizedBox.square(
                dimension: 160,
                child: RepaintBoundary(
                  key: key,
                  child: ColoredBox(
                    color: const Color(0xff322641),
                    child: RewardArt(
                      unit: id,
                      progress: i / 48,
                      milestone: milestone,
                    ),
                  ),
                ),
              ),
            ),
          );
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              '${frames.path}/${i.toString().padLeft(2, '0')}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    }
  });
}

