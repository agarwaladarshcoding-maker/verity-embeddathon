import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

/// State outlines (DataMeet community maps, CC BY 2.5 India), simplified by src/tools/build_states.py.
class _Geo {
  static Map<String, List<List<Offset>>>? _cache;
  static Future<Map<String, List<List<Offset>>>> load() async {
    if (_cache != null) return _cache!;
    final raw = jsonDecode(await rootBundle.loadString('assets/data/india_states.json')) as Map<String, dynamic>;
    return _cache = raw.map((k, v) => MapEntry(
        k,
        (v as List)
            .map((ring) => (ring as List).map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())).toList())
            .toList()));
  }
}

const _hiNames = {
  'Andhra Pradesh': 'आंध्र प्रदेश', 'Arunachal Pradesh': 'अरुणाचल प्रदेश', 'Assam': 'असम', 'Bihar': 'बिहार',
  'Chandigarh': 'चंडीगढ़', 'Chhattisgarh': 'छत्तीसगढ़', 'Delhi': 'दिल्ली', 'Goa': 'गोवा', 'Gujarat': 'गुजरात',
  'Haryana': 'हरियाणा', 'Himachal Pradesh': 'हिमाचल प्रदेश', 'Jammu & Kashmir': 'जम्मू और कश्मीर',
  'Jharkhand': 'झारखंड', 'Karnataka': 'कर्नाटक', 'Kerala': 'केरल', 'Madhya Pradesh': 'मध्य प्रदेश',
  'Maharashtra': 'महाराष्ट्र', 'Manipur': 'मणिपुर', 'Meghalaya': 'मेघालय', 'Mizoram': 'मिज़ोरम',
  'Nagaland': 'नागालैंड', 'Odisha': 'ओडिशा', 'Puducherry': 'पुदुचेरी', 'Punjab': 'पंजाब', 'Rajasthan': 'राजस्थान',
  'Sikkim': 'सिक्किम', 'Tamil Nadu': 'तमिलनाडु', 'Telangana': 'तेलंगाना', 'Tripura': 'त्रिपुरा',
  'Uttar Pradesh': 'उत्तर प्रदेश', 'Uttarakhand': 'उत्तराखंड', 'West Bengal': 'पश्चिम बंगाल',
  'Lakshadweep': 'लक्षद्वीप', 'Daman & Diu': 'दमन और दीव', 'Dadra & Nagar Haveli': 'दादरा और नगर हवेली',
  'Andaman & Nicobar Islands': 'अंडमान और निकोबार',
};

String stateName(AppState s, String n) => s.code == 'hi' ? (_hiNames[n] ?? n) : n;

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  String? selState;
  Map<String, List<List<Offset>>>? geo;

  @override
  void initState() {
    super.initState();
    _Geo.load().then((g) {
      if (mounted) setState(() => geo = g);
    });
  }

  static const _minLon = 67.8, _maxLon = 97.6, _minLat = 6.4, _maxLat = 37.3;
  Offset _proj(double lon, double lat, Size sz) {
    final k = math.cos(22 * math.pi / 180);
    final w = (_maxLon - _minLon) * k, h = _maxLat - _minLat;
    final scale = math.min(sz.width / w, sz.height / h);
    final ox = (sz.width - w * scale) / 2, oy = (sz.height - h * scale) / 2;
    return Offset(ox + (lon - _minLon) * k * scale, oy + (_maxLat - lat) * scale);
  }

  Map<String, List<Path>> _paths(Size size) => {
        for (final e in geo!.entries)
          e.key: [
            for (final ring in e.value)
              Path()
                ..addPolygon([for (final p in ring) _proj(p.dx, p.dy, size)], true)
          ]
      };

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final kind = s.mapKind;
    final counts = s.stateCounts(kind: kind);
    final maxC = counts.values.fold<int>(1, math.max);
    final common = s.commonKinds();
    final list = s.reports.where((r) => (kind == null || r.kind == kind) && (selState == null || r.state == selState)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final total = counts.values.fold<int>(0, (a, b) => a + b);

    Widget chip(String? k, String label) {
      final on = kind == k;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label, style: body(f, 14, color: on ? const Color(0xFF2A1A12) : C.text)),
          selected: on,
          selectedColor: C.accent,
          backgroundColor: C.surface2,
          side: BorderSide(color: C.line),
          showCheckmark: false,
          onSelected: (_) => setState(() {
            s.setMapKind(k, fromCheck: false);
            selState = null;
          }),
        ),
      );
    }

    return Column(children: [
      TopBar(title: s.t('casesT')),
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          chip(null, s.t('mapAll')),
          // the filter picked from a result card comes first so it is always in view
          for (final e in [...common.where((e) => e.key == kind), ...common.where((e) => e.key != kind)].take(7))
            chip(e.key, '${s.t('k_${e.key}')} · ${e.value}'),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
          if (s.mapFromCheck && kind != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: C.accentDeep, borderRadius: BorderRadius.circular(22)),
              child: Row(children: [
                const Icon(Icons.gpp_maybe_rounded, size: 22),
                const SizedBox(width: 10),
                Expanded(child: Text('${s.t('mapMatch')}: ${s.t('k_$kind')}', style: body(f, 15, w: FontWeight.w600))),
              ]),
            ),
          AspectRatio(
            aspectRatio: 0.95,
            child: geo == null
                ? const Center(child: CircularProgressIndicator(color: C.accent))
                : LayoutBuilder(builder: (ctx, bc) {
                    final size = Size(bc.maxWidth, bc.maxHeight);
                    final paths = _paths(size);
                    return GestureDetector(
                      onTapUp: (d) {
                        String? hit;
                        for (final e in paths.entries) {
                          if (e.value.any((p) => p.contains(d.localPosition))) hit = e.key;
                        }
                        setState(() => selState = hit == selState ? null : hit);
                      },
                      child: CustomPaint(size: size, painter: _StatePainter(paths, counts, maxC, selState)),
                    );
                  }),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Text('0', style: body('DM Sans', 12, color: C.muted)),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(colors: [Color(0xFF3A342E), C.accent, Color(0xFFFFB38F)])),
              ),
            ),
            const SizedBox(width: 8),
            Text('$maxC', style: body('DM Sans', 12, color: C.muted)),
          ]),
          const SizedBox(height: 6),
          Text(
              selState == null
                  ? '${kind == null ? s.t('mapAll') : s.t('k_$kind')} · ${counts.length} · $total ${s.t('mapReports')}\n${s.t('mapTap')}'
                  : '${stateName(s, selState!)} · ${counts[selState] ?? 0} ${s.t('mapReports')}',
              style: body(f, 14, color: C.muted)),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Text(s.t('mapNone'), style: body(f, 15, color: C.muted))
          else
            for (final r in list.take(12))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card2(
                  pad: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(spacing: 8, runSpacing: 6, children: [
                          _Tag(stateName(s, r.state.isEmpty ? r.place : r.state), C.accent, f),
                          _Tag(s.t('k_${r.kind}'), C.surface2, f, fg: C.text),
                        ]),
                        const SizedBox(height: 8),
                        Text(r.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: body('DM Sans', 16)),
                        const SizedBox(height: 6),
                        Text('${r.source}  ·  ${r.date}', style: body('DM Sans', 13, color: C.muted)),
                      ]),
                    ),
                    RoundBtn(Icons.link_rounded, () => launchUrl(Uri.parse(r.link), mode: LaunchMode.externalApplication), size: 42),
                  ]),
                ),
              ),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.info_outline_rounded, size: 18, color: C.muted),
            const SizedBox(width: 10),
            Expanded(child: Text(s.t('mapN2'), style: body(f, 12.5, color: C.muted))),
          ]),
        ]),
      ),
    ]);
  }
}

class _Tag extends StatelessWidget {
  final String text, font;
  final Color bg, fg;
  const _Tag(this.text, this.bg, this.font, {this.fg = const Color(0xFF2A1A12)});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: body(font, 13, color: fg, w: FontWeight.w600)),
      );
}

class _StatePainter extends CustomPainter {
  final Map<String, List<Path>> paths;
  final Map<String, int> counts;
  final int maxC;
  final String? sel;
  _StatePainter(this.paths, this.counts, this.maxC, this.sel);

  @override
  void paint(Canvas canvas, Size size) {
    const low = Color(0xFF3A342E), high = Color(0xFFFFB38F), mid = C.accent;
    Color shade(int c) {
      if (c == 0) return const Color(0xFF2B2824);
      final t = math.sqrt(c / maxC);
      return t < .5 ? Color.lerp(low, mid, t * 2)! : Color.lerp(mid, high, (t - .5) * 2)!;
    }

    for (final e in paths.entries) {
      final fill = Paint()..color = shade(counts[e.key] ?? 0);
      final edge = Paint()..style = PaintingStyle.stroke..strokeWidth = .8..color = const Color(0xFF1F1D1A);
      for (final p in e.value) {
        canvas.drawPath(p, fill);
        canvas.drawPath(p, edge);
      }
    }
    if (sel != null) {
      final ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 2.2..color = C.text;
      for (final p in paths[sel!] ?? const <Path>[]) {
        canvas.drawPath(p, ring);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StatePainter o) => o.counts != counts || o.sel != sel || o.paths.length != paths.length || o.maxC != maxC;
}
