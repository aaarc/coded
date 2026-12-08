import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A pixel-art streak flame. Drive [progress] from zero to one for a reveal.
/// A value of 0.5 holds the portrait. [idle] is an optional looping phase.
class Beacon extends StatelessWidget {
  const Beacon({
    super.key,
    required this.unit,
    required this.progress,
    this.idle = 0,
  });

  final String unit;
  final double progress;
  final double idle;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BeaconPainter(unit, progress, idle),
        ),
      ),
    );
  }
}

// Each row is one logical pixel high. Consecutive equal colors form a single
// painted rectangle so the raster stays sharp even in a tiny collection tile.
class _Run {
  const _Run(this.x, this.width, this.color);
  final int x;
  final int width;
  final String color;
}

class _Sprite {
  _Sprite(String source) {
    final lines = source.trim().split('\n');
    width = lines.fold(0, (maxWidth, line) => math.max(maxWidth, line.length));
    for (final line in lines) {
      final runs = <_Run>[];
      for (int x = 0; x < line.length;) {
        final color = line[x];
        int end = x + 1;
        while (end < line.length && line[end] == color) {
          end++;
        }
        if (color != '.') runs.add(_Run(x, end - x, color));
        x = end;
      }
      rows.add(runs);
    }
  }

  late final int width;
  final rows = <List<_Run>>[];
}

final _flame = _Sprite('''
..................d
.................de
................cdd
...............bcdd
..............bcddc
.............bcdddc
.............cdddc
.............cdddb
.....c......bcdddb........c
.....cd.....bcdddc.......cd
.....cdb....bcddddb.....bcc
.....cddb....cddddcb...bccb
.....bcddb...bcdeeddc..bccb
......cdddb..bcdeeeddb.bccb
......cddddbbcdeeeeddcbbccb
......bcddddcdeeffeedddcccb
..c...bcddddddeefffeeeddccb
..cd..bcdddddeeffffeeeddccb
..cdbbcddddeeefffffeeedccba
..bcddddddeeefffffeeedccba
..bcdddddeeefffffeeedddccba
...cddddeeefffffeeeedddccba
...bcdddeefffffeeeeedddccba
...bcdddeefffeeeeeeedddccba
....bcdddeeeeeedeeeeeddccba
....abcdddeeeddddeeeedccba
.....abcddddddddddeeddccba
......abbcddddddddddccbaa
.......abbccddddddccbaa
.........abbccccccbaa
...........abbbbbaa
''');

// The starting flame carries a small fragment of the unit's optics.
final _evaMark = _Sprite('''
xx......x
.yx....xy
..y....y
''');
final _gypsyMark = _Sprite('''
..xxxyy
.xyyyzzy
xx...yy
''');
final _sazabiMark = _Sprite('''
kkkkkkkk
kkxyyxkk
.kkxxkk
''');

// Unit-01: single-bladed forehead horn, sloped optics and split jaw armor.
final _evaHead = _Sprite('''
........................d
.......................de
......................ded
.....................ded
....................cedc
...................cedc
.......cb.........cedc
.......cdb.......cedc.......bc
.......cddb....bccddcb.....bcc
.......bcddbabccddedcb....bccb
........cddbcdddeeeddcb..bcccb
........bcddcdeeedddcccb.ccccb
........bcdddeeddddcccccddcccb
........acdddedccddddcdddcccb
.........bddddbcddeddcdddcccb
.........bcdccbcdeedcccccddcb
.........bcdbbccdedccbbccdccb
.........bcdbknbcddcbnkbcddcb
.........bbdbkzybcdbxykbcdccb
..........bcdkxyykckyykbcdcb
..........bbdckkyknkykkbdccb
..........abddbkknmnkkbcddba
...........bcddbmnnnmbcdcba
...........abccbmnonmbccbba
...........bbccbkmnmkbcccba
..........bcdcccbkmkbdcccbba
.......bddcddcbcbkkkbccbcddcbb
....bcdedcddcbbbcbbbcbbbcdddedcb
..bcdeedccdcbkmbbcdbcbbkmbcdddedcb
.bcdedcxxcdcknnmkbcbkmnnkbcddxxddcb
.bcdcxxxcdbknmnnmbbbmnnmnkbcdxxxdcb
..bccxycbbknnnkmmbobmmknnnkbbcyxcb
...bbxcb.bkmk...bmbmb...kmkb.bcxbb
....bbb...bb.....bbb.....bb...bbb
''');

// Gipsy Danger: steel-blue helmet, amber panoramic visor, collar and reactor.
final _gypsyHead = _Sprite('''
...............ccccb
.............bcdeeddcb
............bcdedddcccb
...........bcdddccddcccb
..........bcddccnnccdcccb
.........bcddcccnmccddcccb
.........bddcccmnkccddddcb
........bcddddmnnkcddeedccb
........bdedeednmccdeedddcb
........bdddeedcccdeedddccb
........bckbbdddddddddcckcb
.......bcbbxxkkbbccbbkkxbcc
.......bcbyzzzzyxxxxxyyybccb
.......bcbxxyyzzzzyyyyxxbccb
.......bcbbkxxxyyyyxxxkkbccb
.......bcdckbbbkkkkbbccbdccb
........bdccnnbcddcbnnbdccb
........bcdcnmbcdccbmncdccb
.........bcdcmkcddckmcdcbb
.........bbdcbkcccbkbcccb
.......bbccbcdbbckbbccbbccb
....bccdddccbkmmmnnmkbccddccbb
..bcdeedddcccbknnmnkbccddeeddccb
.bcdeedccddddbbkkmkbbdddddcceddccb
bcdddcddcbdedccbbkbbccdedcbccdddccb
bcddcbccbcddccbbxxxxbbccddcbccbdccb
bcdcbbcbcdcccbxyzzyyxbcccdccbcbbccb
.bcb..bbcdccbxyzzyyxxybccdccbb..bcb
..b....bcccbbxyyyzzyyxbbcccb....b
........bbbcbbxxyyyxxbbccbb
...........bcbkxxxxkkbcbc
............bbckkkkbcbb
''');

// Sazabi: long commander fin, recessed mono-eye and raised red shoulder plates.
final _sazabiHead = _Sprite('''
......................d
.....................dd
....................ded
...................dedb
..................cedb
.................cedb
................cddcb
...............bcddcb
.............bbccddccbb
...........bccdddddccdccb
..........bcdeeedddccddccb
.........bcdeeeddddcdddddcb
........bcdeeddddddccdddedcb
........bcdedcccddcccdddedcb
.......bcdddbbccdddccbbdddccb
.......bcddbkkbbccddbbkbddccb
.......bcddkkkkkkbccbkkkbddcb
.......bccbkkkxyykkbkkkkbcccb
......bcccbkkxyzyxkkkkkkbcccb
......bccdbkkkxyykkkbbkbbdcccb
.....bccddcbbbkkkbbcccbccddcccb
.....bcdedccdddccddedcccdeddccb
.....bcdeccbddddccddccbcddedccb
......bcccbmkbccddbcbkmbcddccb
.....bbbcbbnmnbcccbknmmbbcbbbb
...bcddccbbknmmbbbkmnmkbbccdcb
..bcdeedddbbknnnmmnnnkbbddeedcb
.bcdeedddddbbkkmnnmkkbbdddeeddcb
bcdeeddcddddcbkkoobkkbccdddddedcb
bceddccbcddccbyybbbyybccddcbcedcb
bcddcbb..bccbkyybobyykbccb..bcddcb
.bccb.....bbbkmmkkkmmkbbb....bccb
..bb........bkkbbbbbkbb.......bb
''');

class _UnitArt {
  _UnitArt(this.head, this.mark, List<int> colors)
    : palette = Map.fromIterables(
        'oabcdefxyzkmn'.split(''),
        colors.map((value) => Color(0xff000000 | value)),
      );
  final _Sprite head;
  final _Sprite mark;
  final Map<String, Color> palette;
}

final _eva = _UnitArt(_evaHead, _evaMark, [
  0x151126,
  0x322348,
  0x56347f,
  0x8351bc,
  0xb77ded,
  0xdbb2ff,
  0xf8e2ff,
  0x6eab39,
  0xc1ff64,
  0xf0ffbc,
  0x242436,
  0x596477,
  0x9ca5ae,
]);
final _gypsy = _UnitArt(_gypsyHead, _gypsyMark, [
  0x101c29,
  0x20394c,
  0x335673,
  0x4884a3,
  0x75bfd4,
  0xb0e6eb,
  0xe4fffb,
  0xca701f,
  0xffbd54,
  0xffe8a4,
  0x1b2734,
  0x627788,
  0xa3b5b8,
]);
final _sazabi = _UnitArt(_sazabiHead, _sazabiMark, [
  0x21131d,
  0x492432,
  0x75303c,
  0xb8444d,
  0xea685f,
  0xffa084,
  0xffd6a5,
  0x3d8f77,
  0x62f7ba,
  0xc7ffe5,
  0x282333,
  0x786a73,
  0xc4adb1,
]);

class _BeaconPainter extends CustomPainter {
  const _BeaconPainter(this.unit, this.progress, this.idle);
  final String unit;
  final double progress;
  final double idle;

  @override
  void paint(Canvas canvas, Size size) {
    final art = switch (unit) {
      'gypsy' => _gypsy,
      'sazabi' => _sazabi,
      _ => _eva,
    };
    final px = math.min(size.width / 40, size.height / 40);
    if (px <= 0 || !px.isFinite) return;
    final t = progress.clamp(0.0, 1.0);
    final double reveal = Curves.easeInOut.transform(
      (t / 0.48).clamp(0.0, 1.0),
    );
    final paint = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(px);

    // A faint local glow gives the bright pixels light without washing out
    // a dark home screen or affecting the transparent edges of the widget.
    const halo = Rect.fromLTWH(-19, -18, 38, 38);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            art.palette['d']!.withAlpha(44),
            art.palette['d']!.withAlpha(0),
          ],
        ).createShader(halo),
    );

    final phase = (idle % 1) * math.pi * 2;
    final lift = (math.sin(phase) * (1 - reveal)).roundToDouble();
    canvas.translate(0, lift);
    final seam = 20 - 40 * reveal;
    if (reveal < 1) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(-21, -21, 21, seam), doAntiAlias: false);
      _draw(canvas, paint, _flame, art.palette);
      _draw(canvas, paint, art.mark, art.palette, y: 6);
      canvas.restore();
    }
    if (reveal > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(-21, seam, 21, 21), doAntiAlias: false);
      _draw(canvas, paint, art.head, art.palette);
      canvas.restore();
    }
    // Detached embers animate independently of the wipe. Their positions loop
    // on an integer grid, in keeping with the sprite's intentionally hard edges.
    const embers = [(-14, 0.15), (12, 0.80), (15, 0.37), (-10, 0.61)];
    for (final (x, seed) in embers) {
      final age = (idle + seed + t * 1.5) % 1;
      final y = (4 - 24 * age).roundToDouble();
      final brightness = math.sin(age * math.pi);
      paint.color = art.palette['e']!.withAlpha((brightness * 175).round());
      canvas.drawRect(Rect.fromLTWH(x.toDouble(), y, 1, 1), paint);
    }
    if (reveal > 0.02 && reveal < 0.98) {
      paint.color = art.palette['z']!.withAlpha(175);
      for (final x in [-13.0, -8.0, 6.0, 11.0]) {
        canvas.drawRect(Rect.fromLTWH(x, seam.floorToDouble(), 2, 1), paint);
      }
    }
    canvas.restore();
  }

  void _draw(
    Canvas canvas,
    Paint paint,
    _Sprite sprite,
    Map<String, Color> palette, {
    double y = 0,
  }) {
    final left = -(sprite.width / 2).round();
    final top = -(sprite.rows.length / 2).round() + y;
    for (int row = 0; row < sprite.rows.length; row++) {
      for (final run in sprite.rows[row]) {
        paint.color = palette[run.color]!;
        canvas.drawRect(
          Rect.fromLTWH(
            (left + run.x).toDouble(),
            top + row,
            run.width.toDouble(),
            1,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BeaconPainter oldDelegate) =>
      oldDelegate.unit != unit ||
      oldDelegate.progress != progress ||
      oldDelegate.idle != idle;
}
