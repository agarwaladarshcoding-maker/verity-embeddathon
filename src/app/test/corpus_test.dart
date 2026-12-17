import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/corpus.dart';

Future<Corpus> load({bool centre = true}) => Corpus.load(
    (p) => File(p).readAsString(), (p) => File(p).readAsBytes(),
    centre: centre);

void main() {
  test('corpus loads with expected sizes', () async {
    final c = await load();
    expect(c.schemes.length, 123); // 120 embedded + 3 hand-added only (pm-jay, jan-aushadhi, svc-pmay)
    expect(c.vecs['scams']!.n, 172); // 80 original + 92 multilingual exemplars
    expect(c.vecs['legit']!.n, 63);
    expect(c.vecs['news']!.n, 412);
    expect(c.dim, 512);
  });

  test('self-retrieval: each scam row is its own nearest neighbour', () async {
    final c = await load();
    final v = c.vecs['scams']!;
    var ok = 0;
    for (var r = 0; r < v.n; r++) {
      final q = v.data.sublist(r * c.dim, (r + 1) * c.dim);
      if (c.topK('scams', q, 1).first.id == v.ids[r]) ok++;
    }
    expect(ok, v.n);
  });

  test('cross-lingual: Hindi doubling scam finds same-type neighbours', () async {
    for (final centre in [false, true]) {
      final c = await load(centre: centre);
      final v = c.vecs['scams']!;
      final r = v.ids.indexOf('s002'); // Hindi money doubling
      final q = v.data.sublist(r * c.dim, (r + 1) * c.dim);
      final top = c.topK('scams', q, 6).skip(1).map((h) => c.scams[h.id]!['type']).toList();
      // ignore: avoid_print
      print('centre=$centre neighbours of s002 -> $top');
      expect(top.where((t) => t == 'doubling_money').length, greaterThanOrEqualTo(2));
    }
  });

  test('lexical scheme match incl. hand-added and look-alike domain', () async {
    final c = await load();
    expect(c.lexicalSchemes('PM Kisan के 12000 मिलेंगे लिंक pmkisan-apply.in'), contains('pm-kisan'));
    expect(c.lexicalSchemes('आयुष्मान कार्ड बनवाना है'), isNotEmpty);
    expect(c.lexicalSchemes('hello how are you'), isEmpty);
  });
}
