import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

const repo = 'REPO_PLACEHOLDER';

Future<void> logErr(Object e, StackTrace? st) async {
  try {
    final d = await getApplicationDocumentsDirectory();
    await File('${d.path}/planetaria.log').writeAsString(
        '${DateTime.now()} $e\n$st\n\n', mode: FileMode.append);
  } catch (_) {}
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (d) => logErr(d.exception, d.stack);
  ui.PlatformDispatcher.instance.onError = (e, st) { logErr(e, st); return true; };
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));
}

class ImaginaryPainter extends CustomPainter {
  final int seed;
  ImaginaryPainter(this.seed);
  @override
  void paint(Canvas c, Size s) {
    final r = Random(seed);
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF05061A));
    for (int i = 0; i < 500; i++) {
      c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h),
          r.nextDouble() * w * 0.0016 + 0.4,
          Paint()..color = Colors.white.withOpacity(0.3 + r.nextDouble() * 0.7));
    }
    final hue = r.nextDouble() * 360;
    final type = r.nextInt(5);
    Color col(double dh, double sat, double v) =>
        HSVColor.fromAHSV(1, (hue + dh) % 360, sat, v).toColor();
    final centre = Offset(w * (0.4 + r.nextDouble() * 0.2), h * (0.38 + r.nextDouble() * 0.2));
    final rad = w * (0.22 + r.nextDouble() * 0.12);
    final tilt = (r.nextDouble() - 0.5) * 0.7;
    final hasRing = r.nextDouble() < 0.45;
    void ring(bool front) {
      if (!hasRing) return;
      c.save();
      c.translate(centre.dx, centre.dy);
      c.rotate(tilt);
      if (front) c.clipRect(Rect.fromLTWH(-w, 0, 2 * w, h));
      else c.clipRect(Rect.fromLTWH(-w, -h, 2 * w, h));
      final rr = Random(seed + 9);
      for (int i = 0; i < 9; i++) {
        final k = 1.35 + i * 0.07;
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: rad * 2 * k, height: rad * 0.55 * k),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rad * (0.02 + rr.nextDouble() * 0.04)
              ..color = col(30, 0.3, 0.9).withOpacity(0.25 + rr.nextDouble() * 0.5));
      }
      c.restore();
    }
    ring(false);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: centre, radius: rad)));
    c.drawRect(Rect.fromCircle(center: centre, radius: rad),
        Paint()..color = col(0, 0.6, 0.7));
    final n = 40 + r.nextInt(60);
    for (int i = 0; i < n; i++) {
      final p = Paint()..color = col(r.nextDouble() * 80 - 40, 0.3 + r.nextDouble() * 0.5, 0.3 + r.nextDouble() * 0.7).withOpacity(0.5);
      if (type == 0 || type == 1) {
        final y = centre.dy - rad + r.nextDouble() * rad * 2;
        c.drawRect(Rect.fromLTWH(centre.dx - rad, y, rad * 2, rad * (0.03 + r.nextDouble() * 0.12)), p);
      } else {
        final o = Offset(centre.dx + (r.nextDouble() - .5) * rad * 2, centre.dy + (r.nextDouble() - .5) * rad * 2);
        c.drawCircle(o, rad * (0.05 + r.nextDouble() * 0.25), p..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
      }
    }
    if (type == 2 || type == 3) {
      for (int i = 0; i < 25; i++) {
        final o = Offset(centre.dx + (r.nextDouble() - .5) * rad * 1.8, centre.dy + (r.nextDouble() - .5) * rad * 1.8);
        final cr = rad * (0.02 + r.nextDouble() * 0.07);
        c.drawCircle(o, cr, Paint()..color = Colors.black.withOpacity(0.25));
        c.drawCircle(o, cr, Paint()..style = PaintingStyle.stroke..strokeWidth = cr * 0.15..color = Colors.white.withOpacity(0.25));
      }
    }
    final light = Offset(centre.dx - rad * 0.5, centre.dy - rad * 0.5);
    c.drawRect(Rect.fromCircle(center: centre, radius: rad),
        Paint()..shader = ui.Gradient.radial(light, rad * 2.1,
            [Colors.transparent, Colors.black.withOpacity(0.9)], [0.35, 1]));
    c.restore();
    c.drawCircle(centre, rad * 1.02, Paint()
      ..style = PaintingStyle.stroke..strokeWidth = rad * 0.04
      ..color = col(0, 0.4, 1).withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    ring(true);
    for (int i = 0, m = r.nextInt(4); i < m; i++) {
      final a = r.nextDouble() * 2 * pi, d = rad * (1.5 + r.nextDouble());
      final o = centre + Offset(cos(a) * d, sin(a) * d * 0.8);
      final mr = rad * (0.05 + r.nextDouble() * 0.1);
      c.drawCircle(o, mr, Paint()..shader = ui.Gradient.radial(o - Offset(mr * .4, mr * .4), mr * 1.6, [Colors.grey.shade300, Colors.grey.shade900]));
    }
  }
  @override
  bool shouldRepaint(ImaginaryPainter o) => o.seed != seed;
}


class Body {
  final String id, nom;
  final double diam, dist, jour, temp;
  final int lunes;
  const Body(this.id, this.nom, this.diam, this.dist, this.jour, this.temp, this.lunes);
}

const bodies = <Body>[
  Body('sun', 'Soleil', 1392000, 0, -1, 5500, -1),
  Body('mercury', 'Mercure', 4879, 57.9, 4222.6, 167, 0),
  Body('venus', 'Vénus', 12104, 108.2, 2802.0, 464, 0),
  Body('earth', 'Terre', 12756, 149.6, 24.0, 15, 1),
  Body('moon', 'Lune', 3475, 0.384, 708.7, -20, 0),
  Body('mars', 'Mars', 6792, 228.0, 24.7, -65, 2),
  Body('jupiter', 'Jupiter', 142984, 778.5, 9.9, -110, 95),
  Body('saturn', 'Saturne', 120536, 1432.0, 10.7, -140, 274),
  Body('uranus', 'Uranus', 51118, 2867.0, 17.2, -195, 28),
  Body('neptune', 'Neptune', 49528, 4515.0, 16.1, -200, 16),
  Body('pluto', 'Pluton', 2376, 5906.4, 153.3, -225, 5),
];

final Map<int, String> choices = {
  -1: 'Imaginaire',
  -2: 'Système solaire',
  for (int i = 0; i < bodies.length; i++) i: bodies[i].nom,
};

const baseCol = <String, int>{
  'sun': 0xFFFFB300, 'mercury': 0xFF8C8680, 'venus': 0xFFE3C58A, 'earth': 0xFF1F4E9C,
  'moon': 0xFF9A9A9A, 'mars': 0xFFC1552B, 'jupiter': 0xFFD9B38C, 'saturn': 0xFFE4CF9A,
  'uranus': 0xFF9AE0E6, 'neptune': 0xFF2F4FD8, 'pluto': 0xFFB59A85,
};

String sp(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u202F');
    b.write(s[i]);
  }
  return b.toString();
}

String dec(double v) => v.toString().replaceAll('.', ',');

List<String> facts(Body b) {
  final l = <String>['Diamètre : ${sp(b.diam.round())} km'];
  if (b.id == 'moon') {
    l.add('Distance de la Terre : ${dec(b.dist)} million de km');
  } else if (b.id != 'sun') {
    l.add('Distance du Soleil : ${dec(b.dist)} millions de km');
  }
  if (b.jour > 0) l.add('Durée du jour : ${dec(b.jour)} h');
  l.add(b.id == 'sun'
      ? 'Température de surface : ${sp(b.temp.round())} °C'
      : 'Température moyenne : ${sp(b.temp.round())} °C');
  if (b.lunes >= 0) l.add('Lunes : ${b.lunes}');
  return l;
}

void stars(Canvas c, Random r, double w, double h) {
  for (int i = 0; i < 500; i++) {
    c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h), r.nextDouble() * w * 0.0016 + 0.4,
        Paint()..color = Colors.white.withOpacity(0.3 + r.nextDouble() * 0.7));
  }
}

void writeText(Canvas c, String t, Offset at, double size, {FontWeight? fw, Color color = Colors.white}) {
  final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(color: color, fontSize: size, fontWeight: fw)),
      textDirection: TextDirection.ltr)
    ..layout();
  tp.paint(c, at - Offset(tp.width / 2, 0));
}

Offset rp(Random r, Offset ctr, double rad, [double k = 1]) {
  final a = r.nextDouble() * 2 * pi;
  final d = sqrt(r.nextDouble()) * rad * k;
  return ctr + Offset(cos(a) * d, sin(a) * d);
}

void blob(Canvas c, Offset o, double rr, Color col, double blur) {
  final p = Paint()..color = col;
  if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  c.drawCircle(o, rr, p);
}

void bandsDraw(Canvas c, Random r, Offset ctr, double rad, List<int> pal, double blur) {
  double y = ctr.dy - rad;
  while (y < ctr.dy + rad) {
    final hh = rad * (0.04 + r.nextDouble() * 0.14);
    c.drawRect(Rect.fromLTWH(ctr.dx - rad, y, rad * 2, hh),
        Paint()
          ..color = Color(pal[r.nextInt(pal.length)]).withOpacity(0.55 + r.nextDouble() * 0.4)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
    y += hh * 0.8;
  }
}

void cratersDraw(Canvas c, Random r, Offset ctr, double rad, int n) {
  for (int i = 0; i < n; i++) {
    final o = rp(r, ctr, rad, 0.95);
    final cr = rad * (0.015 + r.nextDouble() * r.nextDouble() * 0.09);
    c.drawCircle(o, cr, Paint()..color = Colors.black.withOpacity(0.22));
    c.drawCircle(o, cr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cr * 0.12
      ..color = Colors.white.withOpacity(0.18));
  }
}

void ringsDraw(Canvas c, String id, Offset ctr, double rad, bool front) {
  if (id != 'saturn' && id != 'uranus') return;
  final sat = id == 'saturn';
  final ref = rad * 10;
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(sat ? -0.3 : 1.45);
  c.clipRect(front ? Rect.fromLTWH(-ref, 0, 2 * ref, ref) : Rect.fromLTWH(-ref, -ref, 2 * ref, ref));
  final rr = Random(7);
  final n = sat ? 14 : 3;
  for (int i = 0; i < n; i++) {
    final k = sat ? 1.25 + i * 0.07 : 1.55 + i * 0.05;
    c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rad * 2 * k, height: rad * 2 * k * (sat ? 0.26 : 0.2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rad * (sat ? 0.045 : 0.012)
          ..color = (sat ? const Color(0xFFD8C79A) : const Color(0xFFBFD9DE))
              .withOpacity(sat ? 0.25 + rr.nextDouble() * 0.5 : 0.45));
  }
  c.restore();
}

void drawBody(Canvas c, Random r, String id, Offset ctr, double rad) {
  final disc = Rect.fromCircle(center: ctr, radius: rad);
  if (id == 'sun') {
    c.drawCircle(ctr, rad * 1.3, Paint()
      ..color = const Color(0xFFFF9800).withOpacity(0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.25));
  }
  ringsDraw(c, id, ctr, rad, false);
  c.save();
  c.clipPath(Path()..addOval(disc));
  c.drawRect(disc, Paint()..color = Color(baseCol[id]!));
  switch (id) {
    case 'earth':
      const land = [0xFF3E7D32, 0xFF6B8E3A, 0xFF8D7B4A, 0xFFC2B280];
      for (int i = 0; i < 16; i++) {
        final o = rp(r, ctr, rad, 0.85);
        final col = Color(land[r.nextInt(land.length)]);
        for (int j = 0; j < 6; j++) {
          blob(c, o + Offset((r.nextDouble() - .5) * rad * .25, (r.nextDouble() - .5) * rad * .25),
              rad * (0.06 + r.nextDouble() * 0.12), col, rad * 0.01);
        }
      }
      for (final s in [-1.0, 1.0]) {
        c.drawOval(Rect.fromCenter(center: Offset(ctr.dx, ctr.dy + s * rad * 0.98), width: rad * 1.3, height: rad * 0.45),
            Paint()..color = Colors.white.withOpacity(0.9));
      }
      for (int i = 0; i < 45; i++) {
        c.drawOval(
            Rect.fromCenter(center: rp(r, ctr, rad), width: rad * (0.15 + r.nextDouble() * 0.4), height: rad * (0.03 + r.nextDouble() * 0.06)),
            Paint()
              ..color = Colors.white.withOpacity(0.35 + r.nextDouble() * 0.4)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.02));
      }
      break;
    case 'mars':
      for (int i = 0; i < 14; i++) {
        blob(c, rp(r, ctr, rad), rad * (0.08 + r.nextDouble() * 0.2),
            Color(r.nextBool() ? 0xFF8B3A1E : 0xFFD9895A).withOpacity(0.5), rad * 0.04);
      }
      c.drawOval(Rect.fromCenter(center: Offset(ctr.dx, ctr.dy - rad * 0.97), width: rad * 0.5, height: rad * 0.18),
          Paint()..color = Colors.white.withOpacity(0.85));
      cratersDraw(c, r, ctr, rad, 8);
      break;
    case 'mercury':
      for (int i = 0; i < 15; i++) {
        blob(c, rp(r, ctr, rad), rad * (0.08 + r.nextDouble() * 0.2),
            Color(r.nextBool() ? 0xFF6E6A66 : 0xFFB5AFA8).withOpacity(0.5), rad * 0.04);
      }
      cratersDraw(c, r, ctr, rad, 70);
      break;
    case 'moon':
      for (int i = 0; i < 8; i++) {
        blob(c, rp(r, ctr, rad, 0.8), rad * (0.1 + r.nextDouble() * 0.2), const Color(0xFF5E5E5E).withOpacity(0.55), rad * 0.03);
      }
      cratersDraw(c, r, ctr, rad, 55);
      break;
    case 'venus':
      bandsDraw(c, r, ctr, rad, const [0xFFE8CF9B, 0xFFD9B77A, 0xFFF2DFB5, 0xFFC9A35F], rad * 0.04);
      for (int i = 0; i < 12; i++) {
        blob(c, rp(r, ctr, rad), rad * (0.1 + r.nextDouble() * 0.2), const Color(0xFFFFF1CC).withOpacity(0.25), rad * 0.05);
      }
      break;
    case 'jupiter':
      bandsDraw(c, r, ctr, rad, const [0xFFE8D2B0, 0xFFB5835A, 0xFFF2E6D0, 0xFF9C6B47, 0xFFD9B38C], rad * 0.012);
      c.drawOval(Rect.fromCenter(center: ctr + Offset(rad * (r.nextDouble() * 0.8 - 0.4), rad * 0.28), width: rad * 0.38, height: rad * 0.2),
          Paint()
            ..color = const Color(0xFFB4492F).withOpacity(0.9)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.01));
      break;
    case 'saturn':
      bandsDraw(c, r, ctr, rad, const [0xFFE8D9A8, 0xFFC9AE74, 0xFFF0E4C0], rad * 0.02);
      break;
    case 'uranus':
      bandsDraw(c, r, ctr, rad, const [0xFF9AE0E6, 0xFF8AD2DC, 0xFFB0EAEE], rad * 0.04);
      break;
    case 'neptune':
      bandsDraw(c, r, ctr, rad, const [0xFF2F4FD8, 0xFF3B5FE8, 0xFF2440B0], rad * 0.03);
      c.drawOval(Rect.fromCenter(center: ctr + Offset(-rad * 0.2, rad * 0.25), width: rad * 0.3, height: rad * 0.16),
          Paint()
            ..color = const Color(0xFF14246E).withOpacity(0.8)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.015));
      for (int i = 0; i < 5; i++) {
        c.drawOval(Rect.fromCenter(center: rp(r, ctr, rad, 0.8), width: rad * (0.2 + r.nextDouble() * 0.3), height: rad * 0.025),
            Paint()
              ..color = Colors.white.withOpacity(0.6)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.01));
      }
      break;
    case 'pluto':
      for (int i = 0; i < 20; i++) {
        blob(c, rp(r, ctr, rad), rad * (0.06 + r.nextDouble() * 0.15),
            Color(const [0xFF8A6A55, 0xFFC8B2A0, 0xFF6B5445][r.nextInt(3)]).withOpacity(0.55), rad * 0.03);
      }
      final hc = Offset(ctr.dx + rad * 0.1, ctr.dy + rad * 0.05);
      final hs = rad * 0.35;
      final hp = Path()
        ..moveTo(hc.dx, hc.dy + hs)
        ..cubicTo(hc.dx - hs * 1.6, hc.dy - hs * 0.2, hc.dx - hs * 0.7, hc.dy - hs * 1.3, hc.dx, hc.dy - hs * 0.4)
        ..cubicTo(hc.dx + hs * 0.7, hc.dy - hs * 1.3, hc.dx + hs * 1.6, hc.dy - hs * 0.2, hc.dx, hc.dy + hs);
      c.drawPath(hp, Paint()
        ..color = const Color(0xFFF1E6DA)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.02));
      cratersDraw(c, r, ctr, rad, 8);
      break;
    case 'sun':
      c.drawRect(disc, Paint()
        ..shader = ui.Gradient.radial(ctr, rad,
            [const Color(0xFFFFF4B0), const Color(0xFFFFB300), const Color(0xFFE65100)], [0, 0.7, 1]));
      for (int i = 0; i < 400; i++) {
        blob(c, rp(r, ctr, rad), rad * (0.01 + r.nextDouble() * 0.03),
            (r.nextBool() ? Colors.white : const Color(0xFFE65100)).withOpacity(0.15), rad * 0.01);
      }
      for (int i = 0; i < 6; i++) {
        blob(c, rp(r, ctr, rad, 0.6), rad * (0.02 + r.nextDouble() * 0.03), const Color(0xFF3E1A00).withOpacity(0.7), rad * 0.008);
      }
      break;
  }
  if (id != 'sun') {
    final light = Offset(ctr.dx - rad * 0.5, ctr.dy - rad * 0.5);
    c.drawRect(disc, Paint()
      ..shader = ui.Gradient.radial(light, rad * 2.1, [Colors.transparent, Colors.black.withOpacity(0.9)], [0.35, 1]));
  }
  c.restore();
  const atmo = <String, int>{
    'earth': 0xFF6EA8FF, 'venus': 0xFFFFE0A0, 'mars': 0xFFFFB38A, 'uranus': 0xFFBFF4F8,
    'neptune': 0xFF6A8CFF, 'pluto': 0xFF8FB8FF, 'jupiter': 0xFFFFE0C0, 'saturn': 0xFFFFF0C0,
  };
  if (atmo.containsKey(id)) {
    c.drawCircle(ctr, rad * 1.01, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rad * 0.05
      ..color = Color(atmo[id]!).withOpacity(0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.04));
  }
  ringsDraw(c, id, ctr, rad, true);
}

class PlanetPainter extends CustomPainter {
  final int seed, sel;
  final bool info;
  PlanetPainter(this.seed, this.sel, this.info);

  @override
  void paint(Canvas c, Size s) {
    if (sel == -1) {
      ImaginaryPainter(seed).paint(c, s);
      return;
    }
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF05061A));
    stars(c, Random(seed), w, h);
    if (sel == -2) {
      poster(c, s, seed);
      return;
    }
    final b = bodies[sel];
    double rad = w * 0.30;
    if (b.id == 'saturn') rad = w * 0.19;
    if (b.id == 'uranus') rad = w * 0.24;
    drawBody(c, Random(seed), b.id, Offset(w / 2, h * (info ? 0.36 : 0.5)), rad);
    if (info) {
      writeText(c, b.nom, Offset(w / 2, h * 0.70), w * 0.075, fw: FontWeight.bold);
      double y = h * 0.79;
      for (final f in facts(b)) {
        writeText(c, f, Offset(w / 2, y), w * 0.03);
        y += w * 0.05;
      }
    }
  }

  void poster(Canvas c, Size s, int seed) {
    final w = s.width, h = s.height;
    writeText(c, 'Le Système solaire', Offset(w / 2, h * 0.02), w * 0.07, fw: FontWeight.bold);
    final ps = bodies.where((b) => const ['mercury', 'venus', 'earth', 'mars', 'jupiter', 'saturn', 'uranus', 'neptune'].contains(b.id)).toList();
    final cw = w / 2, ch = h * 0.88 / 4, top = h * 0.1;
    for (int i = 0; i < ps.length; i++) {
      final b = ps[i];
      final row = i ~/ 2, col = i % 2;
      final ctr = Offset(cw * col + cw / 2, top + ch * row + ch * 0.4);
      final rad = ch * 0.3 * pow(b.diam / 142984, 0.4).toDouble();
      drawBody(c, Random(seed + i * 101), b.id, ctr, rad);
      writeText(c, b.nom, Offset(ctr.dx, top + ch * row + ch * 0.84), w * 0.035);
    }
  }

  @override
  bool shouldRepaint(PlanetPainter o) => o.seed != seed || o.sel != sel || o.info != info;
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _S();
}

class _S extends State<Home> {
  int seed = Random().nextInt(1 << 32) ^ DateTime.now().microsecondsSinceEpoch;
  final used = <int>{};
  int sel = -1;
  bool info = true;
  String ver = '';
  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) { if (mounted) setState(() => ver = p.version); });
    WidgetsBinding.instance.addPostFrameCallback((_) => checkUpdate());
  }
  void gen() {
    do { seed = Random().nextInt(1 << 32) ^ DateTime.now().microsecondsSinceEpoch; } while (!used.add(seed));
    setState(() {});
  }
  Future<ui.Image> render() async {
    const w = 2480.0, h = 3508.0;
    final rec = ui.PictureRecorder();
    PlanetPainter(seed, sel, info).paint(Canvas(rec), const Size(w, h));
    return rec.endRecording().toImage(w.toInt(), h.toInt());
  }
  Future<List<int>> png() async =>
      (await (await render()).toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  Future<void> save() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/planete_$seed.png');
    await f.writeAsBytes(await png());
    msg('Enregistre : ${f.path}');
  }
  Future<void> printIt() async {
    final bytes = Uint8List.fromList(await png());
    await Printing.layoutPdf(onLayout: (fmt) async {
      final d = pw.Document();
      d.addPage(pw.Page(pageFormat: fmt, margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover)));
      return d.save();
    });
  }
  void msg(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  Future<void> checkUpdate({bool manual = false}) async {
    try {
      final cur = (await PackageInfo.fromPlatform()).version;
      final r = await http.get(
          Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'Planetaria'})
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw Exception('GitHub a répondu ${r.statusCode}');
      final j = jsonDecode(r.body);
      final last = (j['tag_name'] as String).replaceFirst('v', '');
      List<int> p(String v) => v.split('.').map(int.parse).toList();
      final a = p(last), b = p(cur);
      bool newer = false;
      for (int i = 0; i < 3; i++) {
        if (a[i] != b[i]) { newer = a[i] > b[i]; break; }
      }
      if (!newer) {
        if (manual && mounted) msg('Vous avez la dernière version ($cur).');
        return;
      }
      if (!mounted) return;
      final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
        title: Text('Version $last disponible'),
        content: Text('Vous avez la $cur. Installer la mise à jour ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Plus tard')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Installer')),
        ]));
      if (ok == true) {
        final assets = (j['assets'] as List).cast<Map>();
        final ext = Platform.isAndroid ? '.apk' : '.zip';
        final a1 = assets.firstWhere((x) => (x['name'] as String).endsWith(ext));
        await launchUrl(Uri.parse(a1['browser_download_url']), mode: LaunchMode.externalApplication);
      }
    } catch (e, st) {
      logErr(e, st);
      if (manual && mounted) msg('Recherche impossible : $e');
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Planetaria $ver')),
    body: Column(children: [
      Expanded(child: Center(child: AspectRatio(aspectRatio: 210 / 297,
          child: CustomPaint(painter: PlanetPainter(seed, sel, info))))),
      SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
        for (final e in choices.entries) Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(e.value), selected: sel == e.key, onSelected: (_) => setState(() => sel = e.key))),
        Padding(padding: const EdgeInsets.all(4), child: FilterChip(label: const Text('Fiche'), selected: info, onSelected: (v) => setState(() => info = v))),
      ])),
      Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: [
        FilledButton.icon(onPressed: gen, icon: const Icon(Icons.public), label: const Text('Nouvelle planete')),
        OutlinedButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Sauvegarder')),
        OutlinedButton.icon(onPressed: () => checkUpdate(manual: true), icon: const Icon(Icons.system_update), label: const Text('Mise à jour')),
        OutlinedButton.icon(onPressed: printIt, icon: const Icon(Icons.print), label: const Text('Imprimer')),
      ])),
    ]),
  );
}
