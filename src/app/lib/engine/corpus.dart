// Component 3: corpus loading and retrieval. Pure Dart (no Flutter imports) so it can be tested headless.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

typedef ReadText = Future<String> Function(String path);
typedef ReadBytes = Future<Uint8List> Function(String path);

class Hit {
  final String id;
  final double sim;
  const Hit(this.id, this.sim);
  @override
  String toString() => '$id:${sim.toStringAsFixed(3)}';
}

class VecSet {
  final List<String> ids;
  final Float32List data; // row-major, ids.length x dim
  final int dim;
  VecSet(this.ids, this.data, this.dim);
  int get n => ids.length;
}

/// Everything the checker knows. Registry records stay as raw JSON maps.
class Corpus {
  final Map<String, Map<String, dynamic>> schemes; // id -> record (120 embedded + hand-added)
  final Map<String, Map<String, dynamic>> scams, legit, fakes, channels, news;
  final Map<String, VecSet> vecs; // schemes, scams, legit, fakes, channels, news
  final Float32List mean; // corpus mean used for centring
  final bool centred;
  final int dim;
  final List<MapEntry<String, String>> _aliasIndex; // normalised alias -> scheme id, longest first

  Corpus._(this.schemes, this.scams, this.legit, this.fakes, this.channels, this.news, this.vecs, this.mean,
      this.centred, this.dim, this._aliasIndex);

  static String normKey(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s\-_.,:;()/\\]+'), '').replaceAll('\u0D7B', '\u0D28').replaceAll('\u0D7D', '\u0D32');  // Malayalam chillu forms: match a stem inside a suffixed word

  static Future<Corpus> load(ReadText text, ReadBytes bytes, {bool centre = true}) async {
    Future<Map<String, dynamic>> j(String f) async => jsonDecode(await text('assets/data/$f.json'));
    Map<String, Map<String, dynamic>> byId(List l) =>
        {for (final e in l) (e as Map<String, dynamic>)['id'] as String: e};

    final schemeList = [
      ...(await j('schemes'))['schemes'] as List,
      ...(await j('schemes_handadded'))['schemes'] as List,
    ];
    final manifest = jsonDecode(await text('assets/vectors/manifest.json')) as Map<String, dynamic>;
    final vecs = <String, VecSet>{};
    for (final name in manifest.keys) {
      final ids = List<String>.from(manifest[name]['ids']);
      final dim = manifest[name]['dim'] as int;
      final b = await bytes('assets/vectors/$name.bin');
      final data = Float32List.view(Uint8List.fromList(b).buffer, 0, ids.length * dim);
      vecs[name] = VecSet(ids, data, dim);
    }
    final dim = vecs['schemes']!.dim;

    // mean of the "decision" sets (not news) for centring
    final mean = Float32List(dim);
    var cnt = 0;
    for (final s in ['schemes', 'scams', 'legit', 'fakes', 'channels']) {
      final v = vecs[s]!;
      for (var r = 0; r < v.n; r++) {
        for (var d = 0; d < dim; d++) {
          mean[d] += v.data[r * dim + d];
        }
        cnt++;
      }
    }
    for (var d = 0; d < dim; d++) {
      mean[d] /= cnt;
    }
    // complaint exemplars (optional asset): unit-length rows, centred with the same mean as everything else
    try {
      final gl = jsonDecode(await text('assets/data/grievance_vectors.json')) as List;
      final gd = Float32List(gl.length * dim);
      for (var r = 0; r < gl.length; r++) {
        final raw = gl[r]['v'] as List;
        var n = 0.0;
        for (var d = 0; d < dim; d++) {
          final x = (raw[d] as num).toDouble();
          gd[r * dim + d] = x;
          n += x * x;
        }
        n = math.sqrt(n);
        for (var d = 0; d < dim; d++) {
          gd[r * dim + d] /= n == 0 ? 1 : n;
        }
      }
      vecs['grievance'] = VecSet([for (final g in gl) g['id'] as String], gd, dim);
    } catch (_) {}
    if (centre) {
      for (final v in vecs.values) {
        for (var r = 0; r < v.n; r++) {
          _centreRow(v.data, r * dim, dim, mean);
        }
      }
    }

    final schemes = byId(schemeList);
    final alias = <MapEntry<String, String>>[];
    for (final s in schemeList) {
      final id = s['id'] as String;
      for (final a in [s['name'], ...(s['aliases'] as List? ?? [])]) {
        final k = normKey(a as String);
        if (k.length >= 4) alias.add(MapEntry(k, id));
        // short form without a trailing "(ABBR)"
        final short = normKey(a.replaceAll(RegExp(r'\s*\([^)]*\)'), ''));
        if (short.length >= 4 && short != k) alias.add(MapEntry(short, id));
      }
    }
    alias.sort((a, b) => b.key.length.compareTo(a.key.length));

    return Corpus._(
      schemes,
      byId((await j('scam_patterns'))['exemplars']),
      byId((await j('legit_exemplars'))['exemplars']),
      byId((await j('known_fakes'))['claims']),
      byId((await j('channels'))['channels']),
      byId((await j('news_reports'))['reports']),
      vecs,
      mean,
      centre,
      dim,
      alias,
    );
  }

  static void _centreRow(Float32List d, int off, int dim, Float32List mean) {
    var n = 0.0;
    for (var i = 0; i < dim; i++) {
      d[off + i] -= mean[i];
      n += d[off + i] * d[off + i];
    }
    n = math.sqrt(n);
    if (n > 0) {
      for (var i = 0; i < dim; i++) {
        d[off + i] /= n;
      }
    }
  }

  /// Prepares a raw query embedding (truncate to [dim], L2-normalise, then centre like the corpus).
  Float32List prepareQuery(List<double> raw) {
    final q = Float32List(dim);
    var n = 0.0;
    for (var i = 0; i < dim; i++) {
      q[i] = raw[i].toDouble();
      n += q[i] * q[i];
    }
    n = math.sqrt(n);
    for (var i = 0; i < dim; i++) {
      q[i] /= n == 0 ? 1 : n;
    }
    if (centred) _centreRow(q, 0, dim, mean);
    return q;
  }

  /// Top-[k] cosine matches of [q] in [set] (corpus rows are unit length).
  List<Hit> topK(String set, Float32List q, int k) {
    final v = vecs[set]!;
    final hits = <Hit>[];
    for (var r = 0; r < v.n; r++) {
      var s = 0.0;
      final off = r * dim;
      for (var d = 0; d < dim; d++) {
        s += v.data[off + d] * q[d];
      }
      hits.add(Hit(v.ids[r], s));
    }
    hits.sort((a, b) => b.sim.compareTo(a.sim));
    return hits.take(k).toList();
  }

  static double meanSim(List<Hit> h) =>
      h.isEmpty ? 0 : h.map((e) => e.sim).reduce((a, b) => a + b) / h.length;

  /// Scheme ids whose name or alias appears in [text] (longest alias wins; ties keep all).
  /// Widely used national schemes. Among near ties in similarity they are listed first, because someone who
  /// describes a general need ("farmer, need money") is far more likely to want these than a niche programme.
  static const flagship = {
    'pm-kisan', 'kcc', 'pmfby', 'pmmy', 'pmay-g', 'pmay-u', 'ab-pmjay', 'pm-jay', 'pm-jay-vay-vandana', 'pmuy', 'sukanya',
    'apy', 'mgnrega', 'pmjdy', 'pm-svanidhi', 'pmv', 'pmsgmb', 'e-shram', 'pm-sym', 'pmjjby', 'pmsby', 'lakhpati-didi',
    'nsp', 'pmegp', 'pmkvy-sp', 'pmmvy', 'nsap-ignoaps', 'ignwps', 'igndps', 'pmkmdy', 'jsy1', 'beti-bachao', 'pm-kusum',
  };
  static const flagshipBoost = 0.05;

  /// Scheme finder ranking: name matches first, then Param 2 similarity (+ a small nudge for flagship schemes).
  /// Only schemes with similarity >= [minSim] are returned.
  List<String> findSchemes(String text, Float32List q, {int k = 5, double minSim = 0.40}) {
    final out = <String>[...lexicalSchemes(text)];
    final hits = topK('schemes', q, 12);
    final scored = [for (final h in hits) (h.id, h.sim + (flagship.contains(h.id) ? flagshipBoost : 0), h.sim)];
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    for (final h in scored) {
      if (h.$3 >= minSim && !out.contains(h.$1)) out.add(h.$1);
    }
    // A misspelt or very short name can land just under [minSim] while still clearly ranking one scheme first.
    // Keep that single scheme when it leads the runner-up; nonsense queries sit far lower and still return nothing.
    if (out.isEmpty && scored.length >= 2) {
      final byRaw = [...hits]..sort((a, b) => b.sim.compareTo(a.sim));
      if (byRaw[0].sim >= 0.33 && byRaw[0].sim - byRaw[1].sim >= 0.03) out.add(byRaw[0].id);
    }
    return out.take(k).toList();
  }

  List<String> lexicalSchemes(String text) {
    final k = normKey(text);
    final found = <String>[];
    for (final e in _aliasIndex) {
      if (k.contains(e.key) && !found.contains(e.value)) found.add(e.value);
    }
    return found;
  }
}
