import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/claims.dart';
import 'package:verity/engine/corpus.dart';
import 'package:verity/engine/verdict.dart';

const lab = {'V': V.verified, 'D': V.distorted, 'S': V.scam, 'C': V.cant, 'G': V.grievance};
const setsDir = '../../evaluation/sets';
const outDir = '../../evaluation/results';

/// mode: 'full' (Param 2 + rules), 'rules' (no embedding: rules + alias match), 'keyword' (alias match only).
Future<Map<String, dynamic>> runSet(String file, {String mode = 'full', Thresholds? th, Corpus? corpus}) async {
  final c = corpus ?? await Corpus.load((p) => File(p).readAsString(), (p) => File(p).readAsBytes());
  final cache = jsonDecode(File('assets/data/query_cache.json').readAsStringSync()) as Map<String, dynamic>;
  final items = jsonDecode(File('$setsDir/$file').readAsStringSync()) as List;
  final byLabel = <String, List<int>>{}; // label -> [ok, n]
  final byLang = <String, List<int>>{};
  final conf = <String, Map<String, int>>{};
  final misses = <Map<String, dynamic>>[];
  final rows = <Map<String, dynamic>>[];
  var ok = 0, fv = 0, fakes = 0, vOk = 0, vN = 0, vSchemeOk = 0;
  for (final it in items) {
    final text = (it['text'] as String).trim();
    final cl = extractClaims(text);
    V got;
    String? scheme;
    List<String> why = const [];
    var gs = 0.0, lt = 0.0;
    if (mode == 'keyword') {
      final lex = c.lexicalSchemes(cl.text);
      got = lex.isNotEmpty ? V.verified : V.cant;
      scheme = lex.isEmpty ? null : lex.first;
    } else {
      final raw = cache[text];
      if (mode == 'full' && raw == null) throw StateError('not embedded: $text');
      final q = mode == 'full' ? c.prepareQuery(List<double>.from(raw.map((e) => (e as num).toDouble()))) : null;
      final d = decide(c, cl, q, t: th);
      got = d.v;
      scheme = d.schemeId;
      why = d.reasons;
      gs = d.grievScore; lt = d.legitTop;
    }
    final want = lab[it['label']]!;
    final l = it['label'] as String, lg = (it['lang'] ?? 'en') as String;
    final good = got == want;
    rows.add({'lang': lg, 'expected': want.name, 'got': got.name, 'ok': good, 'scheme': scheme ?? '', 'reasons': why.join('|'), 'gs': gs, 'lt': lt, 'text': text});
    byLabel.putIfAbsent(l, () => [0, 0]);
    byLang.putIfAbsent(lg, () => [0, 0]);
    byLabel[l]![1]++;
    byLang[lg]![1]++;
    if (good) {
      ok++;
      byLabel[l]![0]++;
      byLang[lg]![0]++;
    } else {
      misses.add({'label': l, 'got': got.name, 'lang': lg, 'text': text, 'scheme': scheme});
    }
    conf.putIfAbsent(l, () => {});
    conf[l]![got.name] = (conf[l]![got.name] ?? 0) + 1;
    if (l == 'S' || l == 'D') {
      fakes++;
      if (got == V.verified) fv++;
    }
    if (l == 'V') {
      vN++;
      if (got == V.verified) vOk++;
      if (got == V.verified && it['scheme'] != null && scheme == it['scheme']) vSchemeOk++;
    }
  }
  return {
    'set': file, 'mode': mode, 'n': items.length, 'ok': ok, 'acc': ok / items.length,
    'falseVerified': fv, 'fakesAndDistorted': fakes, 'verifiedRight': vOk, 'verifiedN': vN, 'verifiedSchemeRight': vSchemeOk,
    'rows': rows, 'byLabel': byLabel, 'byLang': byLang, 'confusion': conf, 'misses': misses,
  };
}

void main() {
  late Corpus corpus;
  setUpAll(() async {
    corpus = await Corpus.load((p) => File(p).readAsString(), (p) => File(p).readAsBytes());
  });

  test('regression gate: no fake or distorted claim comes back VERIFIED, on every set', () async {
    for (final f in Directory(setsDir).listSync().map((e) => e.path.split('/').last).where((n) => n.endsWith('.json')).toList()..sort()) {
      final r = await runSet(f, corpus: corpus);
      expect(r['falseVerified'], 0, reason: '$f: a fake or distorted claim came back VERIFIED');
    }
  });

  test('write results for every set and mode', () async {
    Directory(outDir).createSync(recursive: true);
    final all = <Map<String, dynamic>>[];
    for (final f in Directory(setsDir).listSync().map((e) => e.path.split('/').last).where((n) => n.endsWith('.json')).toList()..sort()) {
      for (final m in ['full', 'rules', 'keyword']) {
        all.add(await runSet(f, mode: m, corpus: corpus));
      }
    }
    File('$outDir/raw.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(all));
    // one CSV per set with every test message and what the product returned (full engine)
    Directory('$outDir/outputs').createSync(recursive: true);
    String q(String x) => '"${x.replaceAll('"', '""').replaceAll('\n', ' ')}"';
    for (final r in all.where((r) => r['mode'] == 'full')) {
      final b = StringBuffer('language,expected,returned,correct,scheme,reasons,message\n');
      for (final x in r['rows'] as List) {
        b.writeln('${x['lang']},${x['expected']},${x['got']},${x['ok']},${x['scheme']},${x['reasons']},${q(x['text'])}');
      }
      File('$outDir/outputs/${(r['set'] as String).replaceAll('.json', '')}.csv').writeAsStringSync(b.toString());
    }
    for (final r in all) { (r as Map).remove('rows'); }
    for (final r in all) {
      // ignore: avoid_print
      print('${r['set']} ${r['mode']}: ${r['ok']}/${r['n']} = ${(r['acc'] * 100).toStringAsFixed(1)}%  falseVerified ${r['falseVerified']}/${r['fakesAndDistorted']}');
    }
  });
}
