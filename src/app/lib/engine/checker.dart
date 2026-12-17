// Component 6: ties claims + corpus + embedding together. Used by the app.
import 'dart:async';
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

  static Future<Checker> load({Duration timeout = const Duration(seconds: 9)}) async {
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
    // The proxy accepts 2000 characters. A longer forward is sent as its first 1400 and last 500 characters
    // (the hook is at the top, the ask at the bottom); the rules still read all of it.
    final sent = key.length <= 2000 ? key : '${key.substring(0, 1400)} ${key.substring(key.length - 500)}';
    // One retry, only for a fast failure (busy or restarting server). A timeout falls straight back to the
    // offline answer so a dead network never keeps the user waiting twice.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final r = await http
            .post(Uri.parse('$kProxyUrl/embed'), headers: {'content-type': 'application/json'}, body: jsonEncode({'text': sent}))
            .timeout(timeout);
        if (r.statusCode == 429 || r.statusCode >= 500) {
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 800));
            continue;
          }
          return null;
        }
        if (r.statusCode != 200) return null;
        final v = (jsonDecode(r.body)['embedding'] as List).map((e) => (e as num).toDouble()).toList();
        return v.length >= corpus.dim ? corpus.prepareQuery(v) : null;
      } on TimeoutException {
        return null;
      } catch (_) {
        if (attempt == 1) return null;
      }
    }
    return null;
  }

  /// Scheme finder: schemes that best match a plain description of a situation or need.
  /// Name matches come first, then Param 2 similarity above [minSim]. Returns null when offline.
  Future<List<String>?> findSchemes(String text, {int k = 5, double minSim = 0.40}) async {
    final q = await embed(text);
    if (q == null) return null;
    return corpus.findSchemes(extractClaims(text).text, q, k: k, minSim: minSim);
  }

  /// Fewer than 4 letters or digits is not a message: say so instead of guessing.
  static bool tooShort(String text) => RegExp(r'[\p{L}\p{N}]', unicode: true).allMatches(text).length < 4;

  Future<Verdict> check(String text) async {
    if (tooShort(text)) return const Verdict(V.cant, ['rShort']);
    final q = await embed(text);
    return decide(corpus, extractClaims(text), q);
  }
}
