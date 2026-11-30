// Builds the Android icon layers from assets/branding/logo_app_icon.png:
//
//   assets/branding/icon_foreground.png  adaptive-icon foreground (mark only,
//                                        transparent, scaled to the safe zone)
//   assets/branding/icon_monochrome.png  white mark for Android 13+ themed icons
//   android/.../drawable-*/ic_notification.png  white status-bar icon
//
// Then `fvm dart run flutter_launcher_icons` turns them into mipmaps.
//
// Run: fvm dart run tool/generate_icon_layers.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const _source = 'assets/branding/logo_app_icon.png';
const _foregroundOut = 'assets/branding/icon_foreground.png';
const _monochromeOut = 'assets/branding/icon_monochrome.png';

/// Shrinks the mark inside the adaptive-icon canvas so round, squircle and
/// teardrop masks never clip the top of the "L".
const _safeScale = 0.9;

/// Status-bar icon is 24 dp; one file per density.
const _notificationSizes = {
  'mdpi': 24,
  'hdpi': 36,
  'xhdpi': 48,
  'xxhdpi': 72,
  'xxxhdpi': 96,
};

typedef _Rgb = (double, double, double);

void main() {
  final source = img
      .decodePng(File(_source).readAsBytesSync())!
      .convert(numChannels: 4);
  final size = source.width;

  // The indigo background, sampled away from the mark.
  final bgPixel = source.getPixel(size ~/ 2, size ~/ 8);
  final background = (
    bgPixel.r.toDouble(),
    bgPixel.g.toDouble(),
    bgPixel.b.toDouble(),
  );
  const white = (255.0, 255.0, 255.0);
  // The orange dot, sampled at its centre in the source design.
  final dotPixel = source.getPixel(
    (size * 0.617).round(),
    (size * 0.359).round(),
  );
  final orange = (
    dotPixel.r.toDouble(),
    dotPixel.g.toDouble(),
    dotPixel.b.toDouble(),
  );

  final colour = img.Image(width: size, height: size, numChannels: 4);
  final mono = img.Image(width: size, height: size, numChannels: 4);

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = source.getPixel(x, y);
      if (p.a < 250) {
        continue; // Rounded-corner transparency: not part of the mark.
      }
      final pixel = (p.r.toDouble(), p.g.toDouble(), p.b.toDouble());
      // Each pixel is background mixed with either white or orange.
      final (alpha, ink) = _unmix(pixel, background, [white, orange]);
      if (alpha <= 0.02) {
        continue;
      }
      final a = (alpha * 255).round();
      colour.setPixelRgba(
        x,
        y,
        ink.$1.round(),
        ink.$2.round(),
        ink.$3.round(),
        a,
      );
      mono.setPixelRgba(x, y, 255, 255, 255, a);
    }
  }

  File(_foregroundOut).writeAsBytesSync(img.encodePng(_toSafeZone(colour)));
  File(_monochromeOut).writeAsBytesSync(img.encodePng(_toSafeZone(mono)));

  final markOnly = _cropToContent(mono, padding: 0.04);
  for (final MapEntry(key: density, value: px) in _notificationSizes.entries) {
    final dir = Directory('android/app/src/main/res/drawable-$density')
      ..createSync(recursive: true);
    final icon = img.copyResize(
      markOnly,
      width: px,
      height: px,
      interpolation: img.Interpolation.cubic,
    );
    File(
      '${dir.path}/ic_notification.png',
    ).writeAsBytesSync(img.encodePng(icon));
  }

  stdout.writeln(
    'Wrote $_foregroundOut, $_monochromeOut and '
    '${_notificationSizes.length} notification icons.',
  );
}

/// Finds which candidate colour [pixel] is a blend of (with [background]),
/// and how much of it: alpha 0 = pure background, 1 = pure candidate.
(double, _Rgb) _unmix(_Rgb pixel, _Rgb background, List<_Rgb> candidates) {
  var best = (0.0, candidates.first);
  var bestError = double.infinity;
  for (final ink in candidates) {
    final dir = _sub(ink, background);
    final length2 = _dot(dir, dir);
    final alpha = (_dot(_sub(pixel, background), dir) / length2).clamp(
      0.0,
      1.0,
    );
    final mixed = _add(background, _scale(dir, alpha));
    final error = _dot(_sub(pixel, mixed), _sub(pixel, mixed));
    if (error < bestError) {
      bestError = error;
      best = (alpha, ink);
    }
  }
  return best;
}

/// Same canvas size, content shrunk by [_safeScale] around the centre.
img.Image _toSafeZone(img.Image layer) {
  final size = layer.width;
  final inner = (size * _safeScale).round();
  final shrunk = img.copyResize(
    layer,
    width: inner,
    height: inner,
    interpolation: img.Interpolation.cubic,
  );
  final canvas = img.Image(width: size, height: size, numChannels: 4);
  final offset = (size - inner) ~/ 2;
  return img.compositeImage(canvas, shrunk, dstX: offset, dstY: offset);
}

/// Square crop around the non-transparent pixels, plus [padding] (fraction).
img.Image _cropToContent(img.Image layer, {required double padding}) {
  var minX = layer.width;
  var minY = layer.height;
  var maxX = 0;
  var maxY = 0;
  for (var y = 0; y < layer.height; y++) {
    for (var x = 0; x < layer.width; x++) {
      if (layer.getPixel(x, y).a > 8) {
        minX = math.min(minX, x);
        minY = math.min(minY, y);
        maxX = math.max(maxX, x);
        maxY = math.max(maxY, y);
      }
    }
  }
  final side = math.max(maxX - minX, maxY - minY);
  final pad = (side * padding).round();
  final full = side + 2 * pad;
  final cx = (minX + maxX) ~/ 2;
  final cy = (minY + maxY) ~/ 2;
  final square = img.Image(width: full, height: full, numChannels: 4);
  final cropped = img.copyCrop(
    layer,
    x: minX,
    y: minY,
    width: maxX - minX + 1,
    height: maxY - minY + 1,
  );
  return img.compositeImage(
    square,
    cropped,
    dstX: minX - (cx - full ~/ 2),
    dstY: minY - (cy - full ~/ 2),
  );
}

_Rgb _sub(_Rgb a, _Rgb b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
_Rgb _add(_Rgb a, _Rgb b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
_Rgb _scale(_Rgb a, double s) => (a.$1 * s, a.$2 * s, a.$3 * s);
double _dot(_Rgb a, _Rgb b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
