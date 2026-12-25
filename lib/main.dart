import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_filex/open_filex.dart';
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
  runApp(MaterialApp(
      scaffoldMessengerKey: messengerKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
      home: const Home()));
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


final messengerKey = GlobalKey<ScaffoldMessengerState>();
void toast(String t) => messengerKey.currentState?.showSnackBar(SnackBar(content: Text(t)));
final galleryTick = ValueNotifier<int>(0);

const planetIds = ['mercury', 'venus', 'earth', 'mars', 'jupiter', 'saturn', 'uranus', 'neptune'];

double bodyRad(String id, double w) => id == 'saturn' ? w * 0.19 : (id == 'uranus' ? w * 0.24 : w * 0.30);

Future<Uint8List> paintToPng(void Function(Canvas, Size) draw) async {
  const w = 2480.0, h = 3508.0;
  final rec = ui.PictureRecorder();
  draw(Canvas(rec), const Size(w, h));
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final bd = await img.toByteData(format: ui.ImageByteFormat.png);
  return bd!.buffer.asUint8List();
}

Future<ui.Image> decodeImg(Uint8List b) async {
  final codec = await ui.instantiateImageCodec(b);
  return (await codec.getNextFrame()).image;
}

Future<Uint8List> composeA4(Uint8List photo, {String? title, Color bg = const Color(0xFF05061A)}) async {
  final im = await decodeImg(photo);
  final txt = title == null ? null : (title.length > 70 ? title.substring(0, 70) : title);
  return paintToPng((c, s) {
    c.drawRect(Offset.zero & s, Paint()..color = bg);
    final iw = im.width.toDouble(), ih = im.height.toDouble();
    final k = min(s.width / iw, s.height * 0.9 / ih);
    final dst = Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.47), width: iw * k, height: ih * k);
    c.drawImageRect(im, Rect.fromLTWH(0, 0, iw, ih), dst, Paint()..filterQuality = FilterQuality.high);
    if (txt != null) writeText(c, txt, Offset(s.width / 2, s.height * 0.94), s.width * 0.03);
  });
}

Future<void> printPng(Uint8List png) => Printing.layoutPdf(onLayout: (fmt) async {
      final d = pw.Document();
      d.addPage(pw.Page(
          pageFormat: fmt,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.cover)));
      return d.save();
    });

Future<File> savePng(String prefix, Uint8List png) async {
  final d = await getApplicationDocumentsDirectory();
  final f = File('${d.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.png');
  await f.writeAsBytes(png);
  galleryTick.value++;
  return f;
}

Future<Map<String, dynamic>> loadCfg() async {
  try {
    final d = await getApplicationDocumentsDirectory();
    final f = File('${d.path}/planetaria_cfg.json');
    if (await f.exists()) return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
  } catch (e, st) {
    logErr(e, st);
  }
  return {};
}

Future<void> saveCfg(Map<String, dynamic> m) async {
  final d = await getApplicationDocumentsDirectory();
  await File('${d.path}/planetaria_cfg.json').writeAsString(jsonEncode(m));
}

final aiStatus = ValueNotifier<String>('');

Future<Uint8List> hordeImage(String prompt) async {
  const base = 'https://aihorde.net/api/v2';
  final hdr = {'apikey': '0000000000', 'Client-Agent': 'planetaria:1.0:anonymous', 'Content-Type': 'application/json'};
  final r = await http
      .post(Uri.parse('$base/generate/async'),
          headers: hdr,
          body: jsonEncode({
            'prompt': prompt,
            'params': {'width': 512, 'height': 512, 'steps': 20, 'n': 1},
            'nsfw': false,
            'censor_nsfw': true,
            'r2': true
          }))
      .timeout(const Duration(seconds: 30));
  if (r.statusCode != 202 && r.statusCode != 200) throw Exception('AI Horde ${r.statusCode}: ${r.body}');
  final id = jsonDecode(r.body)['id'];
  final deadline = DateTime.now().add(const Duration(minutes: 6));
  while (DateTime.now().isBefore(deadline)) {
    await Future.delayed(const Duration(seconds: 4));
    final c = jsonDecode((await http.get(Uri.parse('$base/generate/check/$id'), headers: hdr).timeout(const Duration(seconds: 20))).body);
    if (c['faulted'] == true) throw Exception('AI Horde : génération échouée');
    aiStatus.value = c['done'] == true
        ? 'Image prête...'
        : 'File d\'attente : position ${c['queue_position'] ?? '?'} - environ ${c['wait_time'] ?? '?'} s';
    if (c['done'] == true) {
      final s = jsonDecode((await http.get(Uri.parse('$base/generate/status/$id'), headers: hdr).timeout(const Duration(seconds: 30))).body);
      final gens = s['generations'] as List;
      if (gens.isEmpty) throw Exception('AI Horde : aucune image');
      final img = gens.first['img'].toString();
      if (img.startsWith('http')) {
        final d = await http.get(Uri.parse(img)).timeout(const Duration(seconds: 60));
        if (d.statusCode == 200) return d.bodyBytes;
        throw Exception('Téléchargement de l\'image : ${d.statusCode}');
      }
      return base64Decode(img);
    }
  }
  throw Exception('AI Horde : délai dépassé');
}

String lastAiError = '';

bool hasKeys(Map<String, dynamic> c) =>
    (c['pollKey'] ?? '').toString().trim().isNotEmpty ||
    ((c['cfAccount'] ?? '').toString().trim().isNotEmpty && (c['cfToken'] ?? '').toString().trim().isNotEmpty);

Future<Uint8List> aiImage(String prompt, Map<String, dynamic> cfg) async {
  final pk = (cfg['pollKey'] ?? '').toString().trim();
  if (pk.isNotEmpty) {
    try {
      final seed = Random().nextInt(1 << 30);
      final r = await http.get(
          Uri.parse('https://gen.pollinations.ai/image/${Uri.encodeComponent(prompt)}?model=flux&width=1024&height=1024&seed=$seed&nologo=true'),
          headers: {'Authorization': 'Bearer $pk'}).timeout(const Duration(seconds: 120));
      if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return r.bodyBytes;
      lastAiError = 'Pollinations ${r.statusCode}';
      logErr('Pollinations ${r.statusCode} ${r.body}', null);
    } catch (e, st) {
      lastAiError = e.toString();
      logErr(e, st);
    }
  }
  final acc = (cfg['cfAccount'] ?? '').toString().trim();
  final tok = (cfg['cfToken'] ?? '').toString().trim();
  if (acc.isNotEmpty && tok.isNotEmpty) {
    try {
      final r = await http.post(
          Uri.parse('https://api.cloudflare.com/client/v4/accounts/$acc/ai/run/@cf/black-forest-labs/flux-1-schnell'),
          headers: {'Authorization': 'Bearer $tok', 'Content-Type': 'application/json'},
          body: jsonEncode({'prompt': prompt, 'steps': 6})).timeout(const Duration(seconds: 90));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body);
        final b64 = j['result']?['image'];
        if (b64 is String) return base64Decode(b64);
      }
      logErr('Cloudflare ${r.statusCode} ${r.body}', null);
    } catch (e, st) {
      logErr(e, st);
    }
  }
  try {
    return await hordeImage(prompt);
  } catch (e, st) {
    lastAiError = e.toString();
    logErr(e, st);
  }
  final seed = Random().nextInt(1 << 30);
  final url = 'https://image.pollinations.ai/prompt/${Uri.encodeComponent(prompt)}?width=1024&height=1024&nologo=true&seed=$seed';
  final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 120));
  if (r.statusCode != 200) throw Exception('Aucun service IA disponible (${r.statusCode}). $lastAiError');
  return r.bodyBytes;
}


Future<String> toEnglishPrompt(String fr, Map<String, dynamic> cfg) async {
  final acc = (cfg['cfAccount'] ?? '').toString().trim();
  final tok = (cfg['cfToken'] ?? '').toString().trim();
  final base = 'https://api.cloudflare.com/client/v4/accounts/$acc/ai/run/';
  final hdr = {'Authorization': 'Bearer $tok', 'Content-Type': 'application/json'};
  if (acc.isNotEmpty && tok.isNotEmpty) {
    try {
      final r = await http.post(Uri.parse('${base}@cf/meta/llama-3.1-8b-instruct'),
          headers: hdr,
          body: jsonEncode({
            'messages': [
              {
                'role': 'system',
                'content': 'You write prompts for an image generator. The user writes in French. Translate and enrich the request into ONE detailed English image prompt of at most 60 words, about space and planets. Keep every detail the user asked for (colors, shapes, objects, numbers). Output only the prompt, without quotes.'
              },
              {'role': 'user', 'content': fr}
            ],
            'max_tokens': 200
          })).timeout(const Duration(seconds: 40));
      if (r.statusCode == 200) {
        final out = jsonDecode(r.body)['result']?['response'];
        if (out is String && out.trim().isNotEmpty) return out.trim();
      }
      logErr('llama ${r.statusCode} ${r.body}', null);
    } catch (e, st) {
      logErr(e, st);
    }
    try {
      final r = await http.post(Uri.parse('${base}@cf/meta/m2m100-1.2b'),
          headers: hdr,
          body: jsonEncode({'text': fr, 'source_lang': 'french', 'target_lang': 'english'})).timeout(const Duration(seconds: 30));
      if (r.statusCode == 200) {
        final out = jsonDecode(r.body)['result']?['translated_text'];
        if (out is String && out.trim().isNotEmpty) return out.trim();
      }
    } catch (e, st) {
      logErr(e, st);
    }
  }
  final pk = (cfg['pollKey'] ?? '').toString().trim();
  if (pk.isNotEmpty) {
    try {
      final ask = 'Translate this French request into ONE detailed English image generation prompt of at most 60 words about space and planets. Keep every detail. Output only the prompt: $fr';
      final r = await http.get(Uri.parse('https://gen.pollinations.ai/text/${Uri.encodeComponent(ask)}'),
          headers: {'Authorization': 'Bearer $pk'}).timeout(const Duration(seconds: 40));
      if (r.statusCode == 200 && r.body.trim().isNotEmpty) return r.body.trim();
    } catch (e, st) {
      logErr(e, st);
    }
  }
  try {
    final r = await http
        .get(Uri.parse('https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(fr)}&langpair=fr|en'))
        .timeout(const Duration(seconds: 20));
    final out = jsonDecode(r.body)['responseData']?['translatedText'];
    if (out is String && out.trim().isNotEmpty) return out.trim();
  } catch (e, st) {
    logErr(e, st);
  }
  return fr;
}

Paint linePaint(double w) => Paint()
  ..style = PaintingStyle.stroke
  ..color = Colors.black
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void lineRings(Canvas c, String id, Offset ctr, double rad, int level, bool front) {
  if (id != 'saturn' && id != 'uranus') return;
  final sat = id == 'saturn';
  final p = linePaint(max(2.0, rad * 0.018));
  final ref = rad * 10;
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(sat ? -0.3 : 1.45);
  if (front) {
    c.clipRect(Rect.fromLTWH(-ref, 0, 2 * ref, ref));
  } else {
    c.clipPath(Path.combine(ui.PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(-ref, -ref, 2 * ref, ref)),
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: rad))));
  }
  final n = sat ? 2 + level : 2;
  for (int i = 0; i < n; i++) {
    final k = sat ? 1.3 + i * 0.22 : 1.5 + i * 0.12;
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: rad * 2 * k, height: rad * 2 * k * (sat ? 0.26 : 0.2)), p);
  }
  c.restore();
}

void gasBands(Canvas c, Random r, Offset ctr, double rad, int count, Paint p) {
  for (int i = 0; i < count; i++) {
    final y = ctr.dy - rad + rad * 2 * (i + 1) / (count + 1);
    c.drawPath(
        Path()
          ..moveTo(ctr.dx - rad, y)
          ..quadraticBezierTo(ctr.dx, y + (r.nextDouble() - .5) * rad * .2, ctr.dx + rad, y + (r.nextDouble() - .5) * rad * .08),
        p);
  }
}

void lineCraters(Canvas c, Random r, Offset ctr, double rad, int n, int level, Paint p) {
  for (int i = 0; i < n; i++) {
    final o = rp(r, ctr, rad, .9);
    final cr = rad * (0.03 + r.nextDouble() * 0.09);
    c.drawCircle(o, cr, p);
    if (level >= 1) c.drawCircle(o, cr * .55, p);
    if (level >= 2) c.drawCircle(o + Offset(cr * .15, cr * .15), cr * .2, p);
  }
}

void lineBody(Canvas c, Random r, String id, Offset ctr, double rad, int level) {
  final m = level + 1;
  final p = linePaint(max(2.0, rad * 0.018));
  final disc = Path()..addOval(Rect.fromCircle(center: ctr, radius: rad));
  lineRings(c, id, ctr, rad, level, false);
  c.drawCircle(ctr, rad, p);
  if (id == 'sun') {
    final path = Path();
    const n = 24;
    for (int i = 0; i <= n * 2; i++) {
      final a = i / (n * 2) * 2 * pi;
      final rr = i.isEven ? rad * 1.06 : rad * 1.3;
      final q = ctr + Offset(cos(a) * rr, sin(a) * rr);
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
    }
    path.close();
    c.drawPath(path, p);
  }
  c.save();
  c.clipPath(disc);
  switch (id) {
    case 'jupiter':
      gasBands(c, r, ctr, rad, 4 + m * 2, p);
      c.drawOval(Rect.fromCenter(center: ctr + Offset(rad * .2, rad * .3), width: rad * .4, height: rad * .2), p);
      break;
    case 'saturn':
      gasBands(c, r, ctr, rad, 3 + m * 2, p);
      break;
    case 'uranus':
      gasBands(c, r, ctr, rad, 2 + m, p);
      break;
    case 'neptune':
      gasBands(c, r, ctr, rad, 3 + m, p);
      c.drawOval(Rect.fromCenter(center: ctr + Offset(-rad * .2, rad * .25), width: rad * .3, height: rad * .16), p);
      break;
    case 'venus':
      for (int i = 0; i < 3 + m * 2; i++) {
        final o = rp(r, ctr, rad, .8);
        c.drawArc(Rect.fromCircle(center: o, radius: rad * (0.1 + r.nextDouble() * .2)), r.nextDouble() * 6, 3.5, false, p);
      }
      break;
    case 'mercury':
    case 'moon':
      lineCraters(c, r, ctr, rad, 8 + m * 8, level, p);
      break;
    case 'mars':
      lineCraters(c, r, ctr, rad, 4 + m * 4, level, p);
      c.drawArc(Rect.fromCenter(center: Offset(ctr.dx, ctr.dy - rad), width: rad * 1.2, height: rad * .5), 0, pi, false, p);
      break;
    case 'pluto':
      final hc = Offset(ctr.dx + rad * 0.1, ctr.dy + rad * 0.05);
      final hs = rad * 0.35;
      c.drawPath(
          Path()
            ..moveTo(hc.dx, hc.dy + hs)
            ..cubicTo(hc.dx - hs * 1.6, hc.dy - hs * 0.2, hc.dx - hs * 0.7, hc.dy - hs * 1.3, hc.dx, hc.dy - hs * 0.4)
            ..cubicTo(hc.dx + hs * 0.7, hc.dy - hs * 1.3, hc.dx + hs * 1.6, hc.dy - hs * 0.2, hc.dx, hc.dy + hs),
          p);
      lineCraters(c, r, ctr, rad, 3 + m * 2, level, p);
      break;
    case 'earth':
      for (int i = 0; i < 3 + m; i++) {
        final o = rp(r, ctr, rad, 0.7);
        final br = rad * (0.12 + r.nextDouble() * 0.15);
        final path = Path();
        const k = 10;
        for (int j = 0; j < k; j++) {
          final a = j / k * 2 * pi;
          final rr = br * (0.65 + r.nextDouble() * 0.5);
          final q = o + Offset(cos(a) * rr, sin(a) * rr);
          if (j == 0) {
            path.moveTo(q.dx, q.dy);
          } else {
            path.lineTo(q.dx, q.dy);
          }
        }
        path.close();
        c.drawPath(path, p);
      }
      for (int i = 0; i < m * 3; i++) {
        c.drawOval(Rect.fromCenter(center: rp(r, ctr, rad, .9), width: rad * .3, height: rad * .08), p);
      }
      break;
    case 'sun':
      lineCraters(c, r, ctr, rad, 3 + m * 2, level, p);
      gasBands(c, r, ctr, rad, 2 + m, p);
      break;
  }
  c.restore();
  lineRings(c, id, ctr, rad, level, true);
}

void lineArt(Canvas c, Size s, int sel, int seed, int level) {
  final w = s.width, h = s.height;
  final r = Random(seed);
  if (sel == -2) {
    writeText(c, 'Le Système solaire à colorier', Offset(w / 2, h * 0.02), w * 0.05, fw: FontWeight.bold, color: Colors.black);
    final cw = w / 2, ch = h * 0.88 / 4, top = h * 0.1;
    for (int i = 0; i < planetIds.length; i++) {
      final b = bodies.firstWhere((x) => x.id == planetIds[i]);
      final ctr = Offset(cw * (i % 2) + cw / 2, top + ch * (i ~/ 2) + ch * 0.4);
      final rad = ch * 0.3 * pow(b.diam / 142984, 0.4).toDouble();
      lineBody(c, Random(seed + i * 101), b.id, ctr, rad, level);
      writeText(c, b.nom, Offset(ctr.dx, top + ch * (i ~/ 2) + ch * 0.84), w * 0.035, color: Colors.black);
    }
    return;
  }
  String id, label;
  if (sel == -1) {
    const ids = ['mercury', 'venus', 'earth', 'mars', 'jupiter', 'saturn', 'uranus', 'neptune', 'moon', 'pluto'];
    id = ids[r.nextInt(ids.length)];
    label = 'Planète surprise';
  } else {
    id = bodies[sel].id;
    label = bodies[sel].nom;
  }
  final ctr = Offset(w / 2, h * 0.42);
  final rad = bodyRad(id, w);
  lineBody(c, r, id, ctr, rad, level);
  final p = linePaint(w * 0.004);
  if (sel == -1) {
    for (int i = 0, n = r.nextInt(3) + 1; i < n; i++) {
      final a = r.nextDouble() * 2 * pi, d = rad * (1.7 + r.nextDouble() * 0.5);
      c.drawCircle(ctr + Offset(cos(a) * d, sin(a) * d * 0.8), rad * (0.06 + r.nextDouble() * 0.08), p);
    }
  }
  for (int i = 0; i < 10; i++) {
    final o = Offset(r.nextDouble() * w, r.nextDouble() * h * 0.78);
    if ((o - ctr).distance < rad * 1.9) continue;
    final k = w * (0.01 + r.nextDouble() * 0.015);
    c.drawLine(o - Offset(k, 0), o + Offset(k, 0), p);
    c.drawLine(o - Offset(0, k), o + Offset(0, k), p);
  }
  writeText(c, label, Offset(w / 2, h * 0.8), w * 0.07, fw: FontWeight.bold, color: Colors.black);
}

class Stroke {
  final List<Offset> pts = [];
  final Color color;
  final double w;
  Stroke(this.color, this.w);
}

class ColorPainter extends CustomPainter {
  final List<Stroke> strokes;
  final int sel, seed, level;
  ColorPainter(this.strokes, this.sel, this.seed, this.level);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Colors.white);
    for (final st in strokes) {
      if (st.pts.isEmpty) continue;
      if (st.pts.length == 1) {
        c.drawCircle(Offset(st.pts[0].dx * s.width, st.pts[0].dy * s.height), st.w * s.width / 2, Paint()..color = st.color);
        continue;
      }
      final path = Path()..moveTo(st.pts[0].dx * s.width, st.pts[0].dy * s.height);
      for (final q in st.pts.skip(1)) {
        path.lineTo(q.dx * s.width, q.dy * s.height);
      }
      c.drawPath(
          path,
          Paint()
            ..color = st.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = st.w * s.width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
    lineArt(c, s, sel, seed, level);
  }
  @override
  bool shouldRepaint(ColorPainter o) => true;
}


Future<void> downloadAndInstall(BuildContext context, String url, String version) async {
  final prog = ValueNotifier<double>(0);
  bool closed = false;
  void close() {
    if (!closed && context.mounted) {
      closed = true;
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
  showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
          title: Text('Téléchargement de la $version'),
          content: ValueListenableBuilder<double>(
              valueListenable: prog,
              builder: (_, v, __) => Column(mainAxisSize: MainAxisSize.min, children: [
                    LinearProgressIndicator(value: v > 0 ? v : null),
                    const SizedBox(height: 8),
                    Text(v > 0 ? '${(v * 100).round()} %' : 'Connexion...'),
                  ]))));
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${Platform.isAndroid ? 'Planetaria-update.apk' : 'Planetaria-update.zip'}');
    final res = await http.Client().send(http.Request('GET', Uri.parse(url)));
    if (res.statusCode != 200) throw Exception('Téléchargement refusé (${res.statusCode})');
    final total = res.contentLength ?? 0;
    int got = 0;
    final sink = file.openWrite();
    await for (final chunk in res.stream) {
      got += chunk.length;
      sink.add(chunk);
      if (total > 0) prog.value = got / total;
    }
    await sink.flush();
    await sink.close();
    close();
    if (Platform.isAndroid) {
      final r = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
      if (r.type != ResultType.done) toast('Installation : ${r.message}');
    } else {
      final exe = Platform.resolvedExecutable;
      final dirApp = File(exe).parent.path;
      final script = "Start-Sleep 2; Expand-Archive -Force '${file.path}' '$dirApp'; Start-Process '$exe'";
      await Process.start('powershell', ['-NoProfile', '-WindowStyle', 'Hidden', '-Command', script], mode: ProcessStartMode.detached);
      exit(0);
    }
  } catch (e, st) {
    logErr(e, st);
    close();
    toast('Mise à jour impossible : $e');
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  String ver = '';
  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => ver = p.version);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => checkUpdate());
  }

  Future<void> checkUpdate({bool manual = false}) async {
    try {
      final cur = (await PackageInfo.fromPlatform()).version;
      final r = await http.get(Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'Planetaria'}).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw Exception('GitHub a répondu ${r.statusCode}');
      final j = jsonDecode(r.body);
      final last = (j['tag_name'] as String).replaceFirst('v', '');
      List<int> p(String v) => v.split('.').map(int.parse).toList();
      final a = p(last), b = p(cur);
      bool newer = false;
      for (int i = 0; i < 3; i++) {
        if (a[i] != b[i]) {
          newer = a[i] > b[i];
          break;
        }
      }
      if (!newer) {
        if (manual) toast('Vous avez la dernière version ($cur).');
        return;
      }
      if (!mounted) return;
      final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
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
        if (!mounted) return;
        await downloadAndInstall(context, a1['browser_download_url'].toString(), last);
      }
    } catch (e, st) {
      logErr(e, st);
      if (manual) toast('Recherche impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Planetaria $ver'), actions: [
          IconButton(tooltip: 'Mise à jour', icon: const Icon(Icons.system_update), onPressed: () => checkUpdate(manual: true)),
        ]),
        body: IndexedStack(index: tab, children: const [PlanetTab(), PhotoTab(), ColorTab(), AiTab(), GalleryTab()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.public), label: 'Planètes'),
            NavigationDestination(icon: Icon(Icons.photo_camera), label: 'Photos NASA'),
            NavigationDestination(icon: Icon(Icons.brush), label: 'Coloriage'),
            NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'IA'),
            NavigationDestination(icon: Icon(Icons.photo_library), label: 'Mes images'),
          ],
        ),
      );
}

class PlanetTab extends StatefulWidget {
  const PlanetTab({super.key});
  @override
  State<PlanetTab> createState() => _PlanetTabState();
}

class _PlanetTabState extends State<PlanetTab> {
  int seed = Random().nextInt(1 << 30);
  final used = <int>{};
  int sel = -1;
  bool info = true;
  void gen() {
    do {
      seed = Random().nextInt(1 << 30) ^ (DateTime.now().microsecondsSinceEpoch & 0x3fffffff);
    } while (!used.add(seed));
    setState(() {});
  }

  Future<Uint8List> png() => paintToPng((c, s) => PlanetPainter(seed, sel, info).paint(c, s));
  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(child: Center(child: AspectRatio(aspectRatio: 210 / 297, child: CustomPaint(painter: PlanetPainter(seed, sel, info))))),
        SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              for (final e in choices.entries)
                Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(label: Text(e.value), selected: sel == e.key, onSelected: (_) => setState(() => sel = e.key))),
              Padding(
                  padding: const EdgeInsets.all(4),
                  child: FilterChip(label: const Text('Fiche'), selected: info, onSelected: (v) => setState(() => info = v))),
            ])),
        Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(spacing: 8, children: [
              FilledButton.icon(onPressed: gen, icon: const Icon(Icons.public), label: const Text('Nouvelle')),
              OutlinedButton.icon(
                  onPressed: () async {
                    await savePng('planete', await png());
                    toast('Enregistré dans Mes images');
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Sauvegarder')),
              OutlinedButton.icon(onPressed: () async => printPng(await png()), icon: const Icon(Icons.print), label: const Text('Imprimer')),
            ])),
      ]);
}

class PhotoTab extends StatefulWidget {
  const PhotoTab({super.key});
  @override
  State<PhotoTab> createState() => _PhotoTabState();
}

class _PhotoTabState extends State<PhotoTab> {
  final ctl = TextEditingController(text: 'Jupiter');
  List<Map<String, String>> results = [];
  Uint8List? chosen;
  String chosenTitle = '';
  bool busy = false;
  static const quick = ['Mercury', 'Venus', 'Earth', 'Moon', 'Mars', 'Jupiter', 'Saturn', 'Uranus', 'Neptune', 'Pluto', 'Sun', 'Nebula', 'Galaxy', 'Comet'];

  Future<void> search(String q) async {
    ctl.text = q;
    setState(() {
      busy = true;
      chosen = null;
    });
    try {
      final r = await http
          .get(Uri.parse('https://images-api.nasa.gov/search?q=${Uri.encodeComponent(q)}&media_type=image&page_size=24'))
          .timeout(const Duration(seconds: 20));
      final items = (jsonDecode(r.body)['collection']['items'] as List);
      final out = <Map<String, String>>[];
      for (final e in items) {
        final d = (e['data'] as List).first;
        final links = e['links'] as List?;
        if (links == null || links.isEmpty) continue;
        out.add(<String, String>{
          'title': d['title'].toString(),
          'thumb': links.first['href'].toString().replaceFirst('http://', 'https://'),
        });
      }
      results = out;
    } catch (e, st) {
      logErr(e, st);
      toast('Recherche impossible : $e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> pick(Map<String, String> m) async {
    setState(() => busy = true);
    try {
      var r = await http.get(Uri.parse(m['thumb']!.replaceFirst('~thumb', '~large')));
      if (r.statusCode != 200) r = await http.get(Uri.parse(m['thumb']!));
      chosen = r.bodyBytes;
      chosenTitle = m['title']!;
    } catch (e, st) {
      logErr(e, st);
      toast('Téléchargement impossible : $e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (chosen != null) {
      return Column(children: [
        Expanded(child: Padding(padding: const EdgeInsets.all(8), child: Image.memory(chosen!))),
        Text(chosenTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(spacing: 8, children: [
              OutlinedButton.icon(onPressed: () => setState(() => chosen = null), icon: const Icon(Icons.arrow_back), label: const Text('Retour')),
              OutlinedButton.icon(
                  onPressed: () async {
                    await savePng('nasa', await composeA4(chosen!, title: chosenTitle));
                    toast('Enregistré dans Mes images');
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Sauvegarder')),
              FilledButton.icon(
                  onPressed: () async => printPng(await composeA4(chosen!, title: chosenTitle)),
                  icon: const Icon(Icons.print),
                  label: const Text('Imprimer A4')),
            ])),
      ]);
    }
    return Column(children: [
      Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            Expanded(
                child: TextField(
                    controller: ctl,
                    onSubmitted: search,
                    decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Chercher une photo (NASA, en anglais)'))),
            IconButton(onPressed: () => search(ctl.text), icon: const Icon(Icons.search)),
          ])),
      SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
            for (final q in quick) Padding(padding: const EdgeInsets.all(4), child: ActionChip(label: Text(q), onPressed: () => search(q))),
          ])),
      if (busy) const LinearProgressIndicator(),
      Expanded(
          child: GridView.count(
              crossAxisCount: 3,
              children: [
                for (final m in results)
                  GestureDetector(onTap: () => pick(m), child: Padding(padding: const EdgeInsets.all(2), child: Image.network(m['thumb']!, fit: BoxFit.cover))),
              ])),
    ]);
  }
}

class ColorTab extends StatefulWidget {
  const ColorTab({super.key});
  @override
  State<ColorTab> createState() => _ColorTabState();
}

class _ColorTabState extends State<ColorTab> {
  int seed = Random().nextInt(1 << 30), sel = 5, level = 1;
  final strokes = <Stroke>[];
  Color color = const Color(0xFFE63946);
  double brush = 0.016;
  static const pal = [
    Color(0xFFE63946), Color(0xFFFF9F1C), Color(0xFFFFDD00), Color(0xFF4CAF50), Color(0xFF00B4D8),
    Color(0xFF3F51B5), Color(0xFF9C27B0), Color(0xFF795548), Color(0xFF1E1E1E), Colors.white,
  ];
  Offset norm(Offset o, Size s) => Offset((o.dx / s.width).clamp(0.0, 1.0), (o.dy / s.height).clamp(0.0, 1.0));
  Future<Uint8List> png() => paintToPng((c, s) => ColorPainter(strokes, sel, seed, level).paint(c, s));
  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
            child: Center(
                child: AspectRatio(
                    aspectRatio: 210 / 297,
                    child: ClipRect(
                        child: LayoutBuilder(builder: (ctx, cons) {
                      final size = Size(cons.maxWidth, cons.maxHeight);
                      return GestureDetector(
                          onPanStart: (d) => setState(() => strokes.add(Stroke(color, brush)..pts.add(norm(d.localPosition, size)))),
                          onPanUpdate: (d) => setState(() {
                                if (strokes.isNotEmpty) strokes.last.pts.add(norm(d.localPosition, size));
                              }),
                          onTapDown: (d) => setState(() => strokes.add(Stroke(color, brush)..pts.add(norm(d.localPosition, size)))),
                          child: CustomPaint(painter: ColorPainter(strokes, sel, seed, level), size: size));
                    }))))),
        SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              for (final e in choices.entries)
                Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                        label: Text(e.value),
                        selected: sel == e.key,
                        onSelected: (_) => setState(() {
                              sel = e.key;
                              strokes.clear();
                            }))),
            ])),
        SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              for (final c in pal)
                GestureDetector(
                    onTap: () => setState(() => color = c),
                    child: Container(
                        width: 38,
                        height: 38,
                        margin: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: color == c ? Colors.amber : Colors.grey, width: color == c ? 4 : 1)))),
              SizedBox(width: 140, child: Slider(min: 0.005, max: 0.05, value: brush, onChanged: (v) => setState(() => brush = v))),
            ])),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Facile')),
                  ButtonSegment(value: 1, label: Text('Moyen')),
                  ButtonSegment(value: 2, label: Text('Détaillé')),
                ],
                selected: {level},
                onSelectionChanged: (v) => setState(() => level = v.first))),
        Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(spacing: 6, children: [
              OutlinedButton(
                  onPressed: () => setState(() {
                        seed = Random().nextInt(1 << 30);
                        strokes.clear();
                      }),
                  child: const Text('Nouveau')),
              OutlinedButton(onPressed: () => setState(() { if (strokes.isNotEmpty) strokes.removeLast(); }), child: const Text('Annuler')),
              OutlinedButton(
                  onPressed: () async {
                    await savePng('coloriage', await png());
                    toast('Enregistré dans Mes images');
                  },
                  child: const Text('Sauvegarder')),
              FilledButton.icon(onPressed: () async => printPng(await png()), icon: const Icon(Icons.print), label: const Text('Imprimer')),
            ])),
      ]);
}

class AiTab extends StatefulWidget {
  const AiTab({super.key});
  @override
  State<AiTab> createState() => _AiTabState();
}

class _AiTabState extends State<AiTab> {
  final ctl = TextEditingController(text: 'une planète de cristal avec des anneaux de feu');
  bool coloring = false, busy = false;
  List<Uint8List> imgs = [];
  int pick = 0, count = 4;
  String sent = '', style = 'Réaliste';
  bool infinite = false, autoSave = false, configured = true;
  int total = 0;
  static const mods = [
    'with two moons', 'with colorful rings', 'at sunrise', 'surrounded by a nebula', 'with glowing aurora',
    'with tiny city lights', 'with giant storms', 'in a golden galaxy', 'with floating islands', 'with a comet passing by',
  ];

  @override
  void initState() {
    super.initState();
    loadCfg().then((c) {
      if (mounted) setState(() => configured = hasKeys(c));
    });
  }

  @override
  void dispose() {
    infinite = false;
    super.dispose();
  }
  static const ideas = [
    'une planète de cristal avec des anneaux de feu',
    'une planète océan avec des baleines volantes',
    'une planète en bonbons géants',
    'une planète forêt lumineuse avec trois lunes',
    'un système solaire dans une bulle de savon',
    'une planète volcan avec des rivières de lave',
    'une planète de glace avec des aurores boréales',
    'un dragon enroulé autour d\'une planète',
    'une planète robot avec des engrenages',
    'une ville dans les anneaux de Saturne',
    'une planète désert avec deux soleils',
    'une planète jardin avec des fleurs géantes',
  ];
  static const styles = <String, String>{
    'Réaliste': 'photorealistic, cinematic lighting',
    'Dessin animé': 'cartoon style, bright colors, friendly',
    'Aquarelle': 'watercolor painting, soft colors',
    'Cristal': 'made of glowing translucent crystal',
    'Néon': 'neon glow, synthwave colors',
    'Peinture à l\'huile': 'oil painting, rich textures',
    'Papier découpé': 'layered paper cut art',
  };

  Future<Uint8List?> safeAi(String p, Map<String, dynamic> cfg) async {
    try {
      return await aiImage(p, cfg);
    } catch (e, st) {
      lastAiError = e.toString();
      logErr(e, st);
      return null;
    }
  }

  Future<void> go() async {
    setState(() {
      busy = true;
      imgs = [];
      pick = 0;
    });
    aiStatus.value = '';
    try {
      final cfg = await loadCfg();
      final subject = await toEnglishPrompt(ctl.text.trim(), cfg);
      final prompt = coloring
          ? 'black and white coloring book page for children, thick clean outlines, no shading, no gray, white background, space theme: $subject'
          : 'space illustration, $subject, ${styles[style]}, ultra detailed, vivid colors, no text';
      if (mounted) setState(() => sent = subject);
      final hasCf = hasKeys(cfg);
      if (hasCf) {
        final rs = await Future.wait(List.generate(count, (_) => safeAi(prompt, cfg)));
        imgs = rs.whereType<Uint8List>().toList();
      } else {
        for (int i = 0; i < count; i++) {
          final r = await safeAi(prompt, cfg);
          if (r != null) {
            imgs = [...imgs, r];
            if (mounted) setState(() {});
          }
        }
      }
      if (imgs.isEmpty) toast('Aucune image reçue (${lastAiError.isEmpty ? 'service indisponible' : lastAiError}). Ajoute une clé dans Réglages IA.');
    } catch (e, st) {
      logErr(e, st);
      toast('Erreur IA : $e');
    }
    if (mounted) setState(() => busy = false);
  }

  void addImg(Uint8List b) {
    final wasEmpty = imgs.isEmpty;
    imgs = [b, ...imgs];
    if (imgs.length > 40) imgs = imgs.sublist(0, 40);
    pick = wasEmpty ? 0 : min(pick + 1, imgs.length - 1);
    total++;
    if (autoSave) savePng('ia', b);
  }

  Future<void> loopInfinite() async {
    if (infinite) {
      setState(() => infinite = false);
      return;
    }
    setState(() {
      infinite = true;
      busy = true;
    });
    final rnd = Random();
    DateTime lastFree = DateTime.fromMillisecondsSinceEpoch(0);
    try {
      final cfg = await loadCfg();
      final hasCf = hasKeys(cfg);
      final subject = await toEnglishPrompt(ctl.text.trim(), cfg);
      if (mounted) setState(() => sent = subject);
      while (infinite && mounted) {
        final st = styles.values.elementAt(rnd.nextInt(styles.length));
        final extra = mods[rnd.nextInt(mods.length)];
        final prompt = coloring
            ? 'black and white coloring book page for children, thick clean outlines, no shading, no gray, white background, space theme: $subject, $extra'
            : 'space illustration, $subject, $st, $extra, ultra detailed, vivid colors, no text';
        Uint8List? r;
        if (hasCf || DateTime.now().difference(lastFree).inSeconds >= 50) {
          if (!hasCf) lastFree = DateTime.now();
          r = await safeAi(prompt, cfg);
        }
        r ??= await paintToPng((c, s) => PlanetPainter(rnd.nextInt(1 << 30), -1, false).paint(c, s));
        if (!mounted || !infinite) break;
        setState(() => addImg(r!));
        await Future.delayed(Duration(seconds: hasCf ? 1 : 2));
      }
    } catch (e, st) {
      logErr(e, st);
      toast('Erreur IA : $e');
    }
    if (mounted) {
      setState(() {
        infinite = false;
        busy = false;
      });
    }
  }

  Future<Uint8List> a4() => composeA4(imgs[pick], bg: coloring ? Colors.white : const Color(0xFF05061A));

  Future<void> settings() async {
    final cfg = await loadCfg();
    final pol = TextEditingController(text: (cfg['pollKey'] ?? '').toString());
    final acc = TextEditingController(text: (cfg['cfAccount'] ?? '').toString());
    final tok = TextEditingController(text: (cfg['cfToken'] ?? '').toString());
    if (!mounted) return;
    await showDialog(
        context: context,
        builder: (_) => AlertDialog(
                title: const Text('Réglages IA'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Option la plus simple : une clé Pollinations gratuite. Connecte-toi avec ton compte GitHub, crée une clé secrète et colle-la ici.'),
                  TextButton(
                      onPressed: () => launchUrl(Uri.parse('https://enter.pollinations.ai'), mode: LaunchMode.externalApplication),
                      child: const Text('Ouvrir enter.pollinations.ai')),
                  TextField(controller: pol, obscureText: true, decoration: const InputDecoration(labelText: 'Clé Pollinations (sk_...)')),
                  const Divider(),
                  const Text('Ou Cloudflare (facultatif) :'),
                  TextField(controller: acc, decoration: const InputDecoration(labelText: 'Account ID')),
                  TextField(controller: tok, obscureText: true, decoration: const InputDecoration(labelText: 'Token API')),
                ])),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
                  FilledButton(
                      onPressed: () async {
                        final c = {'pollKey': pol.text.trim(), 'cfAccount': acc.text.trim(), 'cfToken': tok.text.trim()};
                        await saveCfg(c);
                        if (mounted) setState(() => configured = hasKeys(c));
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Enregistrer')),
                ]));
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(12), children: [
        if (!configured)
          Card(
              child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('IA gratuite sans compte : lente'),
                  subtitle: const Text('Compte 1 à 3 minutes par image. Pour aller vite, ajoute une clé gratuite (connexion GitHub sur Pollinations).'),
                  trailing: TextButton(onPressed: settings, child: const Text('Configurer')))),
        TextField(
            controller: ctl,
            maxLines: 2,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Décris ta planète (en français)')),
        const SizedBox(height: 6),
        const Text('Idées :'),
        SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final i in ideas)
                Padding(padding: const EdgeInsets.only(right: 6), child: ActionChip(label: Text(i), onPressed: () => setState(() => ctl.text = i))),
            ])),
        const Text('Style :'),
        SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final s in styles.keys)
                Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(label: Text(s), selected: style == s, onSelected: (_) => setState(() => style = s))),
            ])),
        SwitchListTile(title: const Text('Page à colorier (noir et blanc)'), value: coloring, onChanged: (v) => setState(() => coloring = v)),
        SwitchListTile(title: const Text('Mode infini : tout sauvegarder automatiquement'), value: autoSave, onChanged: (v) => setState(() => autoSave = v)),
        if (total > 0) Text('$total variantes générées'),
        Row(children: [
          const Text('Nombre d\'images :  '),
          SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('1')),
                ButtonSegment(value: 2, label: Text('2')),
                ButtonSegment(value: 4, label: Text('4')),
              ],
              selected: {count},
              onSelectionChanged: (v) => setState(() => count = v.first)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: busy ? null : go, icon: const Icon(Icons.auto_awesome), label: const Text('Générer')),
          FilledButton.tonalIcon(
              onPressed: (busy && !infinite) ? null : loopInfinite,
              icon: Icon(infinite ? Icons.stop : Icons.all_inclusive),
              label: Text(infinite ? 'Arrêter' : 'Infini')),
          OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      setState(() => ctl.text = ideas[Random().nextInt(ideas.length)]);
                      go();
                    },
              icon: const Icon(Icons.casino),
              label: const Text('Surprise')),
          OutlinedButton.icon(onPressed: settings, icon: const Icon(Icons.settings), label: const Text('Réglages IA')),
        ]),
        if (busy) const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
        if (busy)
          ValueListenableBuilder<String>(valueListenable: aiStatus, builder: (_, v, __) => v.isEmpty ? const SizedBox() : Text(v)),
        if (sent.isNotEmpty)
          Padding(
              padding: const EdgeInsets.all(4),
              child: Text('Compris par l\'IA : $sent', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        if (imgs.isNotEmpty) ...[
          AspectRatio(aspectRatio: 1, child: Image.memory(imgs[pick], fit: BoxFit.contain)),
          SizedBox(
              height: 90,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (int i = 0; i < imgs.length; i++)
                  GestureDetector(
                      onTap: () => setState(() => pick = i),
                      child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(border: Border.all(color: i == pick ? Colors.amber : Colors.transparent, width: 3)),
                          child: Image.memory(imgs[i], width: 80, height: 80, fit: BoxFit.cover))),
              ])),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
                onPressed: () async {
                  await savePng('ia', await a4());
                  toast('Enregistré dans Mes images');
                },
                icon: const Icon(Icons.save),
                label: const Text('Sauvegarder')),
            FilledButton.icon(onPressed: () async => printPng(await a4()), icon: const Icon(Icons.print), label: const Text('Imprimer A4')),
          ]),
        ] else if (!busy)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Choisis une idée ou écris la tienne, puis appuie sur Générer.'))),
      ]);
}

class GalleryTab extends StatelessWidget {
  const GalleryTab({super.key});
  Future<List<File>> list() async {
    final d = await getApplicationDocumentsDirectory();
    final l = d.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList();
    l.sort((a, b) => b.path.compareTo(a.path));
    return l;
  }

  void open(BuildContext context, File f) {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(content: Image.file(f, cacheWidth: 900), actions: [
              TextButton(
                  onPressed: () async {
                    await f.delete();
                    galleryTick.value++;
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Supprimer')),
              FilledButton(onPressed: () async => printPng(await f.readAsBytes()), child: const Text('Imprimer')),
            ]));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      valueListenable: galleryTick,
      builder: (_, __, ___) => FutureBuilder<List<File>>(
          future: list(),
          builder: (ctx, snap) {
            final files = snap.data ?? [];
            if (files.isEmpty) return const Center(child: Text('Aucune image enregistrée pour le moment'));
            return GridView.count(crossAxisCount: 3, children: [
              for (final f in files)
                GestureDetector(onTap: () => open(context, f), child: Padding(padding: const EdgeInsets.all(2), child: Image.file(f, fit: BoxFit.cover, cacheWidth: 300))),
            ]);
          }));
}
