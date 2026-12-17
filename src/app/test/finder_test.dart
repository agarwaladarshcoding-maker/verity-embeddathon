import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/claims.dart';
import 'package:verity/engine/corpus.dart';

/// Scheme finder: a described situation should bring a correct scheme into the top 3 (and top 5).
void main() {
  for (final setName in ['finder_set', 'finder_set_b']) {
  test('scheme finder hit rate: $setName', () async {
    final c = await Corpus.load((p) => File(p).readAsString(), (p) => File(p).readAsBytes());
    final cache = jsonDecode(File('assets/data/query_cache.json').readAsStringSync()) as Map<String, dynamic>;
    final qs = jsonDecode(File('../../evaluation/finder/$setName.json').readAsStringSync()) as List;
    var t1 = 0, t3 = 0, t5 = 0, kw1 = 0;
    final byLang = <String, List<int>>{};
    final rows = <Map<String, dynamic>>[];
    for (final it in qs) {
      final text = (it['text'] as String).trim();
      final accept = List<String>.from(it['accept']);
      final q = c.prepareQuery(List<double>.from(cache[text].map((e) => (e as num).toDouble())));
      // exactly the app's ranking (Corpus.findSchemes)
      final ids = c.findSchemes(extractClaims(text).text, q, k: 8, minSim: 0.0);
      final lex = c.lexicalSchemes(extractClaims(text).text);
      bool hit(int k) => ids.take(k).any(accept.contains);
      if (hit(1)) t1++;
      if (hit(3)) t3++;
      if (hit(5)) t5++;
      if (lex.isNotEmpty && accept.contains(lex.first)) kw1++;
      final l = it['lang'] as String;
      byLang.putIfAbsent(l, () => [0, 0]);
      byLang[l]![1]++;
      if (hit(3)) byLang[l]![0]++;
      rows.add({'lang': l, 'text': text, 'top3': ids.take(3).toList(), 'ok3': hit(3)});
    }
    final n = qs.length;
    final out = {'n': n, 'top1': t1, 'top3': t3, 'top5': t5, 'keywordTop1': kw1, 'byLang': byLang, 'rows': rows};
    Directory('../../evaluation/results').createSync(recursive: true);
    File('../../evaluation/results/$setName.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
    // ignore: avoid_print
    print('$setName n=$n top1=$t1 top3=$t3 top5=$t5 keyword-top1=$kw1');
    expect(t3 / n, greaterThan(0.6), reason: 'scheme finder regressed');
  });
  }
}
