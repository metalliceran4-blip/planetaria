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

class PlanetPainter extends CustomPainter {
  final int seed;
  PlanetPainter(this.seed);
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
  bool shouldRepaint(PlanetPainter o) => o.seed != seed;
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _S();
}

class _S extends State<Home> {
  int seed = Random().nextInt(1 << 32) ^ DateTime.now().microsecondsSinceEpoch;
  final used = <int>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => checkUpdate());
  }
  void gen() {
    do { seed = Random().nextInt(1 << 32) ^ DateTime.now().microsecondsSinceEpoch; } while (!used.add(seed));
    setState(() {});
  }
  Future<ui.Image> render() async {
    const w = 2480.0, h = 3508.0;
    final rec = ui.PictureRecorder();
    PlanetPainter(seed).paint(Canvas(rec), const Size(w, h));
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
  Future<void> checkUpdate() async {
    try {
      final cur = (await PackageInfo.fromPlatform()).version;
      final r = await http.get(Uri.parse('https://api.github.com/repos/$repo/releases/latest'));
      final j = jsonDecode(r.body);
      final last = (j['tag_name'] as String).replaceFirst('v', '');
      List<int> p(String v) => v.split('.').map(int.parse).toList();
      final a = p(last), b = p(cur);
      bool newer = false;
      for (int i = 0; i < 3; i++) { if (a[i] != b[i]) { newer = a[i] > b[i]; break; } }
      if (newer && mounted) {
        final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
          title: Text('Version $last disponible'),
          content: Text('Vous avez la $cur. Installer la mise a jour ?'),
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
      }
    } catch (e, st) { logErr(e, st); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Planetaria')),
    body: Column(children: [
      Expanded(child: Center(child: AspectRatio(aspectRatio: 210 / 297,
          child: CustomPaint(painter: PlanetPainter(seed))))),
      Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: [
        FilledButton.icon(onPressed: gen, icon: const Icon(Icons.public), label: const Text('Nouvelle planete')),
        OutlinedButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Sauvegarder')),
        OutlinedButton.icon(onPressed: printIt, icon: const Icon(Icons.print), label: const Text('Imprimer')),
      ])),
    ]),
  );
}
