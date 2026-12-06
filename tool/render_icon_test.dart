// Renders the app icon PNGs from the same painter the app uses for its
// mark. Run after changing PlaceSettingPainter:
//
//   flutter test tool/render_icon_test.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:carolina_calories/design/components/argyle.dart';
import 'package:carolina_calories/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> render(String path, PlaceSettingPainter painter) async {
  const side = 1024.0;
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), const Size.square(side));
  final image = await recorder.endRecording().toImage(1024, 1024);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('render app icons', () async {
    // iOS and legacy Android: full-bleed navy; the OS rounds the corners.
    await render(
      'assets/icon/app_icon.png',
      const PlaceSettingPainter(ground: Brand.navy, inset: 0.05),
    );
    // Android adaptive foreground: art inside the middle 66% safe zone,
    // over a navy background layer (see pubspec).
    await render(
      'assets/icon/app_icon_foreground.png',
      const PlaceSettingPainter(inset: 0.17),
    );
    expect(File('assets/icon/app_icon.png').lengthSync(), greaterThan(1000));
  });
}
