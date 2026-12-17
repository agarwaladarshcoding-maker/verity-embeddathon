import 'package:flutter_test/flutter_test.dart';
import 'package:verity/l10n/strings.dart';
import 'package:verity/l10n/strings_a.dart';
import 'package:verity/l10n/strings_e.dart';
import 'package:verity/l10n/strings_g.dart';

/// Changing the app language must change every screen, not just the first few. A key whose text is still the English
/// sentence in another language means that screen is half-translated.
void main() {
  // Voice strings only show in the optional voice build. Kashmiri, Bodo, Manipuri and Santali still need native translators.
  const voice = {'voiceT', 'voiceS', 'voiceWarn', 'voiceOff', 'voiceNo', 'voiceDenied', 'listen'};
  const pending = {'brx', 'ks', 'mni', 'sat'};

  test('every interface string is translated (no English left) in the 18 fully covered languages', () {
    final keys = <String>{...kEn.keys, ...?kExtraStrings['en']?.keys, ...?kMoreStrings['en']?.keys}.difference(voice);
    final problems = <String>[];
    for (final l in kLangs) {
      if (l.code == 'en' || pending.contains(l.code)) continue;
      for (final k in keys) {
        final en = tr('en', k);
        if (tr(l.code, k) == en && en.contains(RegExp(r'[A-Za-z]{3}'))) problems.add('${l.code}.$k');
      }
    }
    expect(problems, isEmpty, reason: problems.take(20).join(', '));
  });

  test('placeholders survive translation', () {
    for (final l in kLangs) {
      expect(tr(l.code, 'mapSeen'), contains('{n}'), reason: l.code);
    }
  });
}
