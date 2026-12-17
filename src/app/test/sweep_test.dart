import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/corpus.dart';
import 'package:verity/engine/verdict.dart';
import 'eval_test.dart' show runSet;

/// Prints accuracy per threshold so a value can be chosen on the DEV sets only (never on the sealed set).
void main() {
  test('sweep verifySim on dev sets', () async {
    final c = await Corpus.load((p) => File(p).readAsString(), (p) => File(p).readAsBytes());
    for (final t in [0.45, 0.50, 0.55, 0.60, 0.70]) {
      var ok = 0, n = 0, fv = 0;
      for (final f in ['dev_v1.json', 'heldout_a.json', 'heldout_b.json', 'heldout_c.json']) {
        final r = await runSet(f, th: Thresholds(verifySim: t), corpus: c);
        ok += r['ok'] as int; n += r['n'] as int; fv += r['falseVerified'] as int;
      }
      // ignore: avoid_print
      print('verifySim=$t  $ok/$n  falseVerified=$fv');
    }
  });
}
