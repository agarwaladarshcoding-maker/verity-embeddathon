import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

final _deva = RegExp(r'[ऀ-ॿ]');

/// Hindi gets a Devanagari alias when the registry has one; everything else shows the English name.
String schemeTitle(Scheme sc, AppState s) {
  if (s.code == 'hi') {
    final a = sc.aliases.where(_deva.hasMatch);
    if (a.isNotEmpty) return a.last;
  }
  return sc.name.replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), '');
}

/// First sentence of the official benefit text (English source).
String oneLine(Scheme sc) {
  var t = sc.benefit.replaceAll(RegExp(r'^[\s\-•*]+'), '').replaceAll('\n', ' ');
  t = t.replaceFirst(RegExp(r'^[A-Za-z &]{3,30}:\s*'), '');
  final i = t.indexOf(RegExp(r'\.\s'));
  if (i > 20) t = t.substring(0, i);
  return t.length > 90 ? '${t.substring(0, 88)}…' : t;
}

const _cats = <(String, String, IconData)>[
  ('all', '', Icons.apps_rounded),
  ('farm', 'Farming', Icons.agriculture_rounded),
  ('biz', 'Business', Icons.storefront_rounded),
  ('wom', 'Women & child', Icons.female_rounded),
  ('hlth', 'Health', Icons.favorite_rounded),
  ('edu', 'Education', Icons.school_rounded),
  ('hous', 'Housing', Icons.home_work_rounded),
  ('skill', 'Skills & jobs', Icons.handyman_rounded),
  ('pens', 'Social security', Icons.elderly_rounded),
  ('stat', 'State flagship', Icons.flag_rounded),
];

IconData bucketIcon(String bucket) =>
    _cats.firstWhere((c) => c.$2 == bucket, orElse: () => ('', '', Icons.account_balance_rounded)).$3;

/// Typo-tolerant name match: "pradham mantri kishan" should still find PM Kisan.
/// Compares letter triples of the typed text with the name and each alias (spaces and punctuation ignored).
String _fz(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
Set<String> _tri(String s) => {for (var i = 0; i + 3 <= s.length; i++) s.substring(i, i + 3)};
const _generic = {'yojana', 'yojna', 'scheme', 'pradhan', 'pradham', 'mantri', 'mukhyamantri', 'for', 'the', 'and', 'free', 'card', 'bharat', 'bharath'};
List<String> _words(String s) => s.toLowerCase().split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)).where((w) => w.length >= 4).toList();
int _lev(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

bool fuzzyName(Scheme x, String query) {
  final q = _fz(query);
  if (q.length < 5) return false;
  final qt = _tri(q);
  final qw = _words(query);
  for (final n in [x.name, ...x.aliases]) {
    final t = _fz(n);
    if (t.length < 5) continue;
    // 1) most letter triples of what was typed appear in this name
    if (qt.isNotEmpty && qt.where(_tri(t).contains).length / qt.length >= 0.6) return true;
    // 2) each distinctive typed word is within one or two typos of a word in the name
    final tw = _words(n);
    final key = qw.where((w) => !_generic.contains(w)).toList();
    if (key.isNotEmpty && key.every((w) => tw.any((v) => _lev(w, v) <= (w.length >= 7 ? 2 : 1)))) return true;
  }
  return false;
}

class SchemesPage extends StatefulWidget {
  const SchemesPage({super.key});
  @override
  State<SchemesPage> createState() => _SchemesPageState();
}

class _SchemesPageState extends State<SchemesPage> {
  String cat = 'all';
  String q = '';
  List<Scheme>? semantic; // Param 2 matches for the typed need
  bool searching = false, offline = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Waits for a pause in typing, then asks Param 2 which schemes fit what was written.
  void _onQuery(String v) {
    setState(() => q = v);
    _debounce?.cancel();
    if (v.trim().length < 4) {
      setState(() { semantic = null; searching = false; offline = false; });
      return;
    }
    setState(() => searching = true);
    _debounce = Timer(const Duration(milliseconds: 700), () async {
      final text = v.trim();
      final r = await st(context, listen: false).findSchemes(text);
      if (!mounted || q.trim() != text) return;
      setState(() { semantic = r; offline = r == null; searching = false; });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final bucket = _cats.firstWhere((c) => c.$1 == cat).$2;
    final list = s.schemes.where((x) {
      if (bucket.isNotEmpty && x.bucket != bucket) return false;
      if (q.isEmpty) return true;
      final hay = '${x.name} ${x.aliases.join(' ')} ${x.benefit}'.toLowerCase();
      return hay.contains(q.toLowerCase()) || fuzzyName(x, q);
    }).toList();
    return Column(children: [
      TopBar(title: s.t('schT')),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: TextField(
          onChanged: _onQuery,
          style: body(f, 17),
          decoration: InputDecoration(
            hintText: s.t('sSch'),
            hintStyle: body(f, 17, color: C.muted),
            prefixIcon: Icon(Icons.search_rounded, color: C.muted),
            filled: true,
            fillColor: C.surface2,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(40), borderSide: BorderSide.none),
          ),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final c in _cats)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Pill(Text(s.t(c.$1), style: body(f, 15, color: cat == c.$1 ? const Color(0xFF2A1A12) : C.text)),
                    bg: cat == c.$1 ? C.accent : C.surface2,
                    onTap: () => setState(() => cat = c.$1)),
              ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: [
            if (q.trim().length >= 4 && (searching || offline || (semantic?.isNotEmpty ?? false)))
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Row(children: [
                  const Icon(Icons.auto_awesome_rounded, size: 18, color: C.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(searching ? s.t('bestWait') : offline ? s.t('bestOff') : s.t('best'),
                      style: body(f, 14, color: C.muted))),
                ]),
              ),
            if (!searching && (semantic?.isNotEmpty ?? false))
              for (var i = 0; i < semantic!.length; i++) ...[
                _SchemeCard(semantic![i], () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SchemeDetail(semantic![i], semantic!, i)))),
                const SizedBox(height: 12),
              ],
            if (!searching && (semantic?.isNotEmpty ?? false) && list.isNotEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Divider(color: C.line)),
            if (q.trim().isNotEmpty && !searching && list.isEmpty && (semantic?.isEmpty ?? true))
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 40, 8, 20),
                child: Column(children: [
                  Icon(Icons.search_off_rounded, size: 48, color: C.muted),
                  const SizedBox(height: 14),
                  Text(s.t('noSch'), textAlign: TextAlign.center, style: body(f, 17, color: C.muted)),
                ]),
              ),
            for (var i = 0; i < list.length; i++) ...[
              if (semantic == null || !semantic!.contains(list[i]))
                _SchemeCard(list[i], () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SchemeDetail(list[i], list, i)))),
              if (semantic == null || !semantic!.contains(list[i])) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    ]);
  }
}

class _SchemeCard extends StatelessWidget {
  final Scheme sc;
  final VoidCallback onTap;
  const _SchemeCard(this.sc, this.onTap);
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    return Card2(
      onTap: onTap,
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(radius: 32, backgroundColor: C.surface2, child: Icon(bucketIcon(sc.bucket), color: C.accent, size: 30)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(schemeTitle(sc, s), style: head(s, 21)),
            const SizedBox(height: 4),
            Text(oneLine(sc), maxLines: 2, overflow: TextOverflow.ellipsis, style: body('DM Sans', 15, color: C.muted)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _Tag(sc.level == 'Central' ? s.t('cent') : (sc.state.isEmpty ? s.t('stat') : sc.state)),
              if (sc.domains.isNotEmpty) _Tag(sc.domains.first),
              _Tag(s.t('offi'), ok: true),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Tag extends StatelessWidget {
  final String t;
  final bool ok;
  const _Tag(this.t, {this.ok = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: ok ? C.green : C.surface2, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (ok) ...[const Icon(Icons.check_circle_rounded, size: 15, color: C.greenText), const SizedBox(width: 5)],
          Text(t, style: body(st(context).lang.font, 13, color: ok ? C.greenText : C.text)),
        ]),
      );
}

class SchemeDetail extends StatelessWidget {
  final Scheme sc;
  final List<Scheme> all;
  final int idx;
  const SchemeDetail(this.sc, this.all, this.idx, {super.key});

  List<String> _bullets(String t) => t
      .split(RegExp(r'\n|(?<=\.)\s+-\s'))
      .map((e) => e.replaceAll(RegExp(r'^[\s\-•*]+'), '').trim())
      .where((e) => e.isNotEmpty)
      .take(3)
      .toList();

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final docs = sc.documents.split(RegExp(r'[.,;\n]')).map((e) => e.trim()).where((e) => e.isNotEmpty && e.length < 40).take(5).toList();
    final nav = (String key, bool prev) {
      final j = idx + (prev ? -1 : 1);
      final ok = j >= 0 && j < all.length;
      return Expanded(
        child: Pill(
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (prev) const Icon(Icons.chevron_left_rounded),
            Flexible(child: Text(s.t(key), style: body(f, 15), overflow: TextOverflow.ellipsis)),
            if (!prev) const Icon(Icons.chevron_right_rounded),
          ]),
          bg: Colors.transparent,
          border: ok ? C.line : Colors.transparent,
          pad: const EdgeInsets.symmetric(vertical: 15),
          onTap: ok
              ? () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => SchemeDetail(all[j], all, j)))
              : null,
        ),
      );
    };
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
          Row(children: [
            RoundBtn(Icons.arrow_back_rounded, () => Navigator.pop(context)),
            Expanded(
                child: Text(schemeTitle(sc, s),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body(f, 18, w: FontWeight.w600))),
            RoundBtn(Icons.share_rounded, () {}),
          ]),
          const SizedBox(height: 18),
          Text(sc.name, style: head(s, 32)),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(30)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.verified_user_outlined, size: 18, color: C.greenText),
                const SizedBox(width: 8),
                Text('${s.t('offi')}${sc.domains.isEmpty ? '' : ' · ${sc.domains.first}'}',
                    style: body(f, 15, color: C.greenText)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          _Block(Icons.savings_rounded, s.t('get'), accent: true,
              child: Text(oneLine(sc), style: body('DM Sans', 16, color: C.muted))),
          if (sc.eligibility.isNotEmpty)
            _Block(Icons.eco_rounded, s.t('who'), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final b in _bullets(sc.eligibility))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.check_circle_rounded, size: 20, color: C.muted),
                      const SizedBox(width: 10),
                      Expanded(child: Text(b.length > 120 ? '${b.substring(0, 118)}…' : b, style: body('DM Sans', 15, color: C.muted))),
                    ]),
                  ),
              ],
            )),
          if (docs.isNotEmpty)
            _Block(Icons.description_outlined, s.t('docs'), child: Wrap(
              spacing: 8, runSpacing: 8,
              children: [for (final d in docs) Pill(Text(d, style: body('DM Sans', 14)), pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), bg: C.surface2)],
            )),
          if (sc.neverAsks.isNotEmpty)
            _Block(Icons.gpp_maybe_outlined, s.t('never'), tint: const Color(0xFF4A2D25), accent: true,
                child: Text(sc.neverAsks.join('  ·  '), style: body('DM Sans', 15, color: const Color(0xFFD9B8AC)))),
          const SizedBox(height: 6),
          Pill(
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.public_rounded, color: Color(0xFF2A1A12)),
              const SizedBox(width: 10),
              Text(s.t('open'), style: body(f, 17, w: FontWeight.w600, color: const Color(0xFF2A1A12))),
            ]),
            bg: C.accent,
            pad: const EdgeInsets.symmetric(vertical: 17),
            onTap: () {
              final u = sc.domains.isNotEmpty ? 'https://${sc.domains.first}' : sc.url;
              if (u.isNotEmpty) launchUrl(Uri.parse(u));
            },
          ),
          const SizedBox(height: 12),
          Row(children: [nav('prev', true), const SizedBox(width: 10), nav('next', false)]),
        ]),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final bool accent;
  final Color tint;
  const _Block(this.icon, this.title, {required this.child, this.accent = false, this.tint = C.surface});
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card2(
        bg: tint,
        pad: const EdgeInsets.all(16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 28, backgroundColor: accent ? C.accent : C.surface2,
              child: Icon(icon, color: accent ? const Color(0xFF2A1A12) : C.text, size: 26)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: head(s, 19)),
              const SizedBox(height: 6),
              child,
            ]),
          ),
        ]),
      ),
    );
  }
}
