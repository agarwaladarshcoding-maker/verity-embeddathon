import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// Stylised India outline (lon, lat). Approximate; swap for a proper GeoJSON asset later.
const _india = <(double, double)>[
  (74.3, 34.8), (75.5, 36.0), (77.8, 35.5), (79.0, 34.3), (78.9, 32.8), (78.7, 31.3),
  (79.0, 30.5), (80.2, 30.3), (81.0, 30.2), (80.2, 28.8), (81.9, 27.9), (84.1, 27.5),
  (86.0, 26.6), (88.1, 26.5), (88.9, 27.3), (89.8, 28.2), (91.6, 27.9), (92.1, 26.9),
  (94.5, 27.6), (96.1, 29.4), (97.3, 28.2), (95.4, 26.0), (94.6, 24.8), (93.4, 23.9),
  (93.0, 22.3), (92.3, 23.6), (91.4, 24.1), (91.7, 25.2), (90.0, 25.2), (89.0, 26.0),
  (89.0, 25.3), (88.3, 24.6), (88.7, 23.2), (89.1, 22.1), (88.0, 21.6), (87.0, 21.5),
  (86.4, 20.2), (85.0, 19.3), (84.1, 18.3), (82.3, 16.7), (81.2, 16.3), (80.3, 15.8),
  (80.1, 13.5), (80.3, 12.5), (79.8, 11.3), (79.3, 10.3), (78.1, 8.8), (77.5, 8.1),
  (76.5, 8.8), (75.7, 11.5), (74.8, 12.8), (74.1, 14.5), (73.4, 16.0), (72.8, 18.9),
  (72.8, 20.8), (72.6, 21.4), (72.0, 20.9), (70.5, 20.8), (69.1, 22.3), (70.0, 22.8),
  (68.9, 23.2), (68.2, 23.7), (70.0, 24.2), (70.3, 25.7), (70.0, 27.0), (71.0, 27.8),
  (72.2, 28.8), (73.5, 29.8), (74.6, 31.0), (74.4, 32.3), (75.3, 32.8), (74.2, 33.8),
];

class _Cluster {
  final String place;
  final double lat, lon;
  final List<Report> items = [];
  _Cluster(this.place, this.lat, this.lon);
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  _Cluster? sel;
  int days = 90;

  Offset _proj(double lon, double lat, Size sz) {
    const minLon = 67.5, maxLon = 98.0, minLat = 6.0, maxLat = 37.0;
    final k = math.cos(22 * math.pi / 180);
    final w = (maxLon - minLon) * k, h = maxLat - minLat;
    final scale = math.min(sz.width / w, sz.height / h);
    final ox = (sz.width - w * scale) / 2, oy = (sz.height - h * scale) / 2;
    return Offset(ox + (lon - minLon) * k * scale, oy + (maxLat - lat) * scale);
  }

  List<_Cluster> _clusters(List<Report> rs) {
    final m = <String, _Cluster>{};
    for (final r in rs) {
      m.putIfAbsent(r.place, () => _Cluster(r.place, r.lat, r.lon)).items.add(r);
    }
    return m.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final rs = s.reports.where((r) => (DateTime.tryParse(r.date) ?? DateTime(2000)).isAfter(cutoff)).toList();
    final cl = _clusters(rs);
    final shown = sel != null ? sel!.items : (List.of(rs)..sort((a, b) => b.date.compareTo(a.date))).take(30).toList();
    return Column(children: [
      TopBar(title: s.t('casesT')),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Row(children: [
          Pill(Row(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('d90'), style: body(f, 15)),
            const Icon(Icons.expand_more_rounded, size: 20),
          ]), onTap: () => setState(() => days = days == 90 ? 365 : 90)),
          const SizedBox(width: 10),
          Pill(Row(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('news'), style: body(f, 15)),
            const Icon(Icons.expand_more_rounded, size: 20),
          ])),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
          AspectRatio(
            aspectRatio: 0.92,
            child: LayoutBuilder(builder: (ctx, bc) {
              final size = Size(bc.maxWidth, bc.maxHeight);
              return GestureDetector(
                onTapUp: (d) {
                  _Cluster? best;
                  var bd = 30.0;
                  for (final c in cl) {
                    final dist = (_proj(c.lon, c.lat, size) - d.localPosition).distance;
                    if (dist < bd) { bd = dist; best = c; }
                  }
                  setState(() => sel = best);
                },
                child: Stack(children: [
                  CustomPaint(size: size, painter: _MapPainter(cl, sel, (lo, la) => _proj(lo, la, size))),
                  if (sel != null)
                    Positioned(
                      left: (_proj(sel!.lon, sel!.lat, size).dx + 14).clamp(0, size.width - 140),
                      top: _proj(sel!.lon, sel!.lat, size).dy - 16,
                      child: Pill(Text('${sel!.place} · ${sel!.items.length}', style: body(f, 13)),
                          bg: C.surface, border: C.line, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 7)),
                    ),
                ]),
              );
            }),
          ),
          for (final r in shown.take(12))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card2(
                pad: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(14)),
                        child: Text(r.place, style: body(f, 13, color: const Color(0xFF2A1A12), w: FontWeight.w600)),
                      ),
                      const SizedBox(height: 8),
                      Text(r.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: body('DM Sans', 16)),
                      const SizedBox(height: 6),
                      Text('${r.source}  ·  ${r.date}', style: body('DM Sans', 13, color: C.muted)),
                    ]),
                  ),
                  RoundBtn(Icons.link_rounded, () {}, size: 42),
                ]),
              ),
            ),
          Row(children: [
            const Icon(Icons.info_outline_rounded, size: 18, color: C.muted),
            const SizedBox(width: 10),
            Expanded(child: Text(s.t('mapN'), style: body(f, 12.5, color: C.muted))),
          ]),
        ]),
      ),
    ]);
  }
}

class _MapPainter extends CustomPainter {
  final List<_Cluster> cl;
  final _Cluster? sel;
  final Offset Function(double lon, double lat) proj;
  _MapPainter(this.cl, this.sel, this.proj);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i < _india.length; i++) {
      final p = proj(_india[i].$1, _india[i].$2);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF2B2824));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = const Color(0xFF5A5148));
    for (final c in cl) {
      final p = proj(c.lon, c.lat);
      final r = 2.2 + math.sqrt(c.items.length) * 1.5;
      canvas.drawCircle(p, r * 2.4, Paint()..color = C.accent.withValues(alpha: .10)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(p, r, Paint()..color = const Color(0xFFFF9A6B));
      if (c.place == sel?.place) {
        canvas.drawCircle(p, r + 7, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = C.text);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter o) => o.cl != cl || o.sel != sel;
}
