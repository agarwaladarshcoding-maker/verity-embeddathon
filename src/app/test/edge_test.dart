import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/checker.dart';
import 'package:verity/engine/claims.dart';
import 'package:verity/engine/corpus.dart';
import 'package:verity/engine/verdict.dart';

/// Odd, hostile and huge inputs must never throw, hang or crash the check. Offline mode (no embedding) is used
/// so the test needs no network; the same code runs after the embedding in the app.
void main() {
  late Corpus c;
  setUpAll(() async {
    c = await Corpus.load((p) => File(p).readAsString(), (p) => File(p).readAsBytes());
  });

  final cases = <String, String>{
    'empty': '',
    'spaces': '     \n\t  ',
    'emoji only': '👍👍🙏',
    'punctuation only': '?!?!...',
    'one word': 'hi',
    'digits only': '1234567890',
    'zero width + rtl marks': 'PM​ Kisan ‏‮ 6000',
    'null byte': 'PM Kisan\u0000 6000 per year',
    'lone surrogate': 'PM Kisan \uD800 6000',
    'fullwidth digits': 'PM Kisan ６０００ per year',
    'devanagari digits': 'पीएम किसान ६००० रुपये साल',
    'url only': 'http://pmkisan-claim.xyz',
    'many urls': List.filled(500, 'http://a.b.c/xyz?q=1').join(' '),
    'huge letters': 'a' * 100000,
    'huge digits': '9' * 100000,
    'huge spaces then text': ' ' * 50000 + 'send OTP now',
    'repeated currency': List.filled(3000, '₹5000 ').join(),
    'long hindi paragraph': List.filled(800, 'किसान को सरकार से पैसे मिलते हैं।').join(' '),
    'nested punctuation': '(' * 5000 + ')' * 5000,
  };

  for (final e in cases.entries) {
    test('does not throw or hang: ${e.key}', () {
      final sw = Stopwatch()..start();
      final v = decide(c, extractClaims(e.value), null);
      expect(v.reasons, isNotEmpty);
      expect(sw.elapsedMilliseconds, lessThan(3000), reason: '${e.key} took ${sw.elapsedMilliseconds} ms');
    });
  }

  test('nothing meaningful to check is never called verified or scam', () {
    for (final t in ['', '   ', '👍', '?!', 'hi', '1234567890']) {
      final v = decide(c, extractClaims(t), null);
      expect(v.v, isNot(V.verified), reason: '"$t"');
      expect(v.v, isNot(V.scam), reason: '"$t"');
    }
  });

  test('too-short input is recognised, real short questions are not', () {
    for (final t in ['', ' ', '👍', 'hi', 'ok', '?!']) {
      expect(Checker.tooShort(t), isTrue, reason: '"$t"');
    }
    for (final t in ['PM Kisan?', 'OTP kya hai', 'किसान 6000', 'KYC update link']) {
      expect(Checker.tooShort(t), isFalse, reason: '"$t"');
    }
  });
}
