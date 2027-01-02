import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Chart pictures the bot sends for Hisobot, drawn on the server in the
/// app's colours. The bitmap font has no Uzbek letters, so oʻ and gʻ are
/// written with a plain apostrophe.

const _palette = [
  (0x12, 0xA1, 0x50), // green
  (0x2E, 0x7D, 0xD7), // blue
  (0xF2, 0x9D, 0x38), // orange
  (0x8E, 0x5B, 0xD6), // purple
  (0xE0, 0x56, 0x7A), // pink
  (0x1F, 0xA8, 0xA0), // teal
  (0xD9, 0xA4, 0x00), // yellow
  (0x6B, 0x7A, 0x89), // grey
];

img.ColorRgb8 _c((int, int, int) rgb) => img.ColorRgb8(rgb.$1, rgb.$2, rgb.$3);
final _ink = img.ColorRgb8(0x1B, 0x26, 0x30);
final _quiet = img.ColorRgb8(0x6B, 0x7A, 0x89);
final _rule = img.ColorRgb8(0xE3, 0xE8, 0xEC);
final _white = img.ColorRgb8(255, 255, 255);

/// Plain letters for the bitmap font.
String ascii(String s) => s
    .replaceAll(RegExp('[ʻʼ‘’`´]'), "'")
    .replaceAll('\u00A0', ' ')
    .replaceAll('−', '-')
    .replaceAll('›', '>')
    .replaceAll('·', '-')
    .replaceAll(RegExp(r'[^\x20-\x7E]'), '');

int _width(img.BitmapFont f, String s) {
  var w = 0;
  for (final ch in s.split('')) {
    w += f.characterXAdvance(ch);
  }
  return w;
}

/// Cuts [s] to fit [max] pixels in [f], with dots at the end.
String _fit(img.BitmapFont f, String s, int max) {
  if (_width(f, s) <= max) return s;
  var t = s;
  while (t.isNotEmpty && _width(f, '$t...') > max) {
    t = t.substring(0, t.length - 1);
  }
  return '$t...';
}

/// A ring of [slices] (label, amount text, value) with the total in the
/// middle and a legend beside it.
Uint8List ringChart({
  required String title,
  required String subtitle,
  required String centre,
  required List<(String, String, int)> slices,
}) {
  const w = 900, h = 560;
  final image = img.Image(width: w, height: h);
  img.fill(image, color: _white);
  img.drawString(
    image,
    ascii(title),
    font: img.arial24,
    x: 32,
    y: 24,
    color: _ink,
  );
  img.drawString(
    image,
    ascii(subtitle),
    font: img.arial14,
    x: 32,
    y: 58,
    color: _quiet,
  );

  final total = slices.fold<int>(0, (a, s) => a + s.$3);
  const cx = 230, cy = 320, outer = 190, inner = 118;
  if (total <= 0) {
    img.drawString(
      image,
      "Bu davrda yozuv yo'q",
      font: img.arial24,
      x: 32,
      y: 280,
      color: _quiet,
    );
    return img.encodePng(image);
  }
  // Angles where each slice ends, starting at the top, clockwise.
  final ends = <double>[];
  var acc = 0;
  for (final s in slices) {
    acc += s.$3;
    ends.add(acc / total * 2 * pi);
  }
  for (var y = cy - outer; y <= cy + outer; y++) {
    for (var x = cx - outer; x <= cx + outer; x++) {
      final dx = x - cx, dy = y - cy;
      final r = sqrt(dx * dx + dy * dy);
      if (r > outer || r < inner) continue;
      var a = atan2(dx.toDouble(), -dy.toDouble());
      if (a < 0) a += 2 * pi;
      var i = ends.indexWhere((e) => a <= e);
      if (i < 0) i = ends.length - 1;
      final rgb = _palette[i % _palette.length];
      // Soft edge on the outside and inside of the ring.
      final edge = min(outer - r, r - inner);
      if (edge < 1) {
        final t = edge.clamp(0.0, 1.0);
        image.setPixelRgb(
          x,
          y,
          (255 + (rgb.$1 - 255) * t).round(),
          (255 + (rgb.$2 - 255) * t).round(),
          (255 + (rgb.$3 - 255) * t).round(),
        );
      } else {
        image.setPixelRgb(x, y, rgb.$1, rgb.$2, rgb.$3);
      }
    }
  }
  final c = ascii(centre);
  img.drawString(
    image,
    c,
    font: img.arial24,
    x: cx - _width(img.arial24, c) ~/ 2,
    y: cy - 20,
    color: _ink,
  );
  img.drawString(
    image,
    'jami',
    font: img.arial14,
    x: cx - _width(img.arial14, 'jami') ~/ 2,
    y: cy + 10,
    color: _quiet,
  );

  // Legend.
  const lx = 470;
  var ly = 130;
  for (final (i, s) in slices.take(9).indexed) {
    final rgb = _palette[i % _palette.length];
    img.fillRect(
      image,
      x1: lx,
      y1: ly + 4,
      x2: lx + 16,
      y2: ly + 20,
      color: _c(rgb),
      radius: 4,
    );
    final pct = '${(s.$3 * 100 / total).round()}%';
    img.drawString(
      image,
      _fit(img.arial24, ascii(s.$1), 250),
      font: img.arial24,
      x: lx + 28,
      y: ly,
      color: _ink,
    );
    img.drawString(
      image,
      pct,
      font: img.arial24,
      x: w - 32 - _width(img.arial24, pct),
      y: ly,
      color: _ink,
    );
    img.drawString(
      image,
      ascii(s.$2),
      font: img.arial14,
      x: lx + 28,
      y: ly + 28,
      color: _quiet,
    );
    ly += 46;
  }
  return img.encodePng(image);
}

/// Income and spending side by side for each of [months] (label, income,
/// spending), in one currency.
Uint8List monthBars({
  required String title,
  required String subtitle,
  required List<(String, int, int)> months,
  required String Function(int) short,
}) {
  const w = 900, h = 520;
  final image = img.Image(width: w, height: h);
  img.fill(image, color: _white);
  img.drawString(
    image,
    ascii(title),
    font: img.arial24,
    x: 32,
    y: 24,
    color: _ink,
  );
  img.drawString(
    image,
    ascii(subtitle),
    font: img.arial14,
    x: 32,
    y: 58,
    color: _quiet,
  );
  // Key.
  final green = _c(_palette[0]), orange = _c(_palette[2]);
  img.fillRect(
    image,
    x1: w - 300,
    y1: 30,
    x2: w - 286,
    y2: 44,
    color: green,
    radius: 3,
  );
  img.drawString(
    image,
    'Kirim',
    font: img.arial14,
    x: w - 280,
    y: 29,
    color: _ink,
  );
  img.fillRect(
    image,
    x1: w - 180,
    y1: 30,
    x2: w - 166,
    y2: 44,
    color: orange,
    radius: 3,
  );
  img.drawString(
    image,
    'Xarajat',
    font: img.arial14,
    x: w - 160,
    y: 29,
    color: _ink,
  );

  const top = 110, bottom = 440, left = 40, right = w - 40;
  final maxV = months.fold<int>(1, (m, e) => max(m, max(e.$2, e.$3)));
  img.drawLine(
    image,
    x1: left,
    y1: bottom,
    x2: right,
    y2: bottom,
    color: _rule,
    thickness: 2,
  );
  final slot = (right - left) / max(1, months.length);
  const bar = 34;
  for (final (i, m) in months.indexed) {
    final x0 = (left + slot * i + slot / 2).round();
    final hs = [
      ((bottom - top) * m.$2 / maxV).round(),
      ((bottom - top) * m.$3 / maxV).round(),
    ];
    // Two labels at almost the same height would run into each other,
    // so the taller bar's label moves up a line.
    final close = (hs[0] - hs[1]).abs() < 20;
    for (final (j, v, col) in [(0, m.$2, green), (1, m.$3, orange)]) {
      final hgt = hs[j];
      final lift = close && hgt >= hs[1 - j] && (hgt > hs[1 - j] || j == 1)
          ? 18
          : 0;
      final x = j == 0 ? x0 - bar - 3 : x0 + 3;
      if (hgt > 0) {
        img.fillRect(
          image,
          x1: x,
          y1: bottom - hgt,
          x2: x + bar,
          y2: bottom,
          color: col,
          radius: 4,
        );
      }
      final label = v == 0 ? '' : short(v);
      if (label.isNotEmpty) {
        img.drawString(
          image,
          ascii(label),
          font: img.arial14,
          x: x + bar ~/ 2 - _width(img.arial14, label) ~/ 2,
          y: bottom - hgt - 20 - lift,
          color: _quiet,
        );
      }
    }
    final l = ascii(m.$1);
    img.drawString(
      image,
      l,
      font: img.arial14,
      x: x0 - _width(img.arial14, l) ~/ 2,
      y: bottom + 12,
      color: _ink,
    );
  }
  return img.encodePng(image);
}
