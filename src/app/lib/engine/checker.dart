// Component 6: ties claims + corpus + embedding together. Used by the app.
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'claims.dart';
import 'corpus.dart';
import 'verdict.dart';

/// Where the embedding proxy lives. Hosted proxy by default (src/server/vercel). Override with --dart-define=PROXY_URL=http://<your-ip>:8787 for a local proxy.
const kProxyUrl = String.fromEnvironment('PROXY_URL', defaultValue: 'https://verity-proxy-flax.vercel.app');

class Checker {
  final Corpus corpus;
  final Map<String, List<double>> _cache; // pre-embedded demo/eval messages
  final Duration timeout;
  Checker._(this.corpus, this._cache, this.timeout);

  static Future<Checker> load({Duration timeout = const Duration(seconds: 8)}) async {
    final corpus = await Corpus.load(
      (p) => rootBundle.loadString(p),
      (p) async => (await rootBundle.load(p)).buffer.asUint8List(),
    );
    final raw = jsonDecode(await rootBundle.loadString('assets/data/query_cache.json')) as Map<String, dynamic>;
    final cache = {for (final e in raw.entries) e.key: List<double>.from((e.value as List).map((x) => (x as num).toDouble()))};
    return Checker._(corpus, cache, timeout);
  }

  /// 512-d query vector, or null when offline (the verdict then runs on rules and aliases only).
  Future<Float32List?> embed(String text) async {
    final key = text.trim();
    final hit = _cache[key];
    if (hit != null) return corpus.prepareQuery(hit);
    try {
      final r = await http
          .post(Uri.parse('$kProxyUrl/embed'), headers: {'content-type': 'application/json'}, body: jsonEncode({'text': key}))
          .timeout(timeout);
      if (r.statusCode != 200) return null;
      final v = (jsonDecode(r.body)['embedding'] as List).map((e) => (e as num).toDouble()).toList();
      return v.length >= corpus.dim ? corpus.prepareQuery(v) : null;
    } catch (_) {
      return null;
    }
  }

  /// Scheme finder: schemes that best match a plain description of a situation or need.
  /// Name matches come first, then Param 2 similarity above [minSim]. Returns null when offline.
  Future<List<String>?> findSchemes(String text, {int k = 5, double minSim = 0.40}) async {
    final q = await embed(text);
    if (q == null) return null;
    return corpus.findSchemes(extractClaims(text).text, q, k: k, minSim: minSim);
  }

  Future<Verdict> check(String text) async {
    final q = await embed(text);
    return decide(corpus, extractClaims(text), q);
  }
}
