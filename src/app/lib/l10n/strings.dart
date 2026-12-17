import 'strings_a.dart';
import 'strings_b.dart';
import 'strings_c.dart';
import 'strings_e.dart';
import 'strings_g.dart';
import 'strings_h.dart';

/// One supported language. [font] is the Noto family used for its script.
class Lang {
  final String code, native, font;
  final bool rtl;
  const Lang(this.code, this.native, this.font, {this.rtl = false});
}

const kLangs = <Lang>[
  Lang('en', 'English', 'DM Sans'),
  Lang('hi', 'हिन्दी', 'Noto Sans Devanagari'),
  Lang('bn', 'বাংলা', 'Noto Sans Bengali'),
  Lang('ta', 'தமிழ்', 'Noto Sans Tamil'),
  Lang('te', 'తెలుగు', 'Noto Sans Telugu'),
  Lang('mr', 'मराठी', 'Noto Sans Devanagari'),
  Lang('gu', 'ગુજરાતી', 'Noto Sans Gujarati'),
  Lang('kn', 'ಕನ್ನಡ', 'Noto Sans Kannada'),
  Lang('ml', 'മലയാളം', 'Noto Sans Malayalam'),
  Lang('pa', 'ਪੰਜਾਬੀ', 'Noto Sans Gurmukhi'),
  Lang('or', 'ଓଡ଼ିଆ', 'Noto Sans Oriya'),
  Lang('as', 'অসমীয়া', 'Noto Sans Bengali'),
  Lang('ur', 'اردو', 'Noto Nastaliq Urdu', rtl: true),
  Lang('ne', 'नेपाली', 'Noto Sans Devanagari'),
  Lang('sa', 'संस्कृत', 'Noto Sans Devanagari'),
  Lang('kok', 'कोंकणी', 'Noto Sans Devanagari'),
  Lang('brx', 'बड़ो', 'Noto Sans Devanagari'),
  Lang('doi', 'डोगरी', 'Noto Sans Devanagari'),
  Lang('ks', 'کٲشُر', 'Noto Nastaliq Urdu', rtl: true),
  Lang('mai', 'मैथिली', 'Noto Sans Devanagari'),
  Lang('mni', 'ꯃꯤꯇꯩꯂꯣꯟ', 'Noto Sans Meetei Mayek'),
  Lang('sat', 'ᱥᱟᱱᱛᱟᱲᱤ', 'Noto Sans Ol Chiki'),
  Lang('sd', 'سنڌي', 'Noto Naskh Arabic', rtl: true),
];

const _tables = <String, Map<String, String>>{
  'en': kEn, 'hi': kHi, 'bn': kBn, 'ta': kTa, 'te': kTe, 'mr': kMr,
  'gu': kGu, 'kn': kKn, 'ml': kMl, 'pa': kPa, 'or': kOr, 'as': kAs,
  'ur': kUr, 'ne': kNe, 'sa': kSa, 'kok': kKok, 'brx': kBrx, 'doi': kDoi,
  'ks': kKs, 'mai': kMai, 'mni': kMni, 'sat': kSat, 'sd': kSd,
};

Lang langOf(String code) =>
    kLangs.firstWhere((l) => l.code == code, orElse: () => kLangs.first);

/// Looks a key up in [code]'s table, falling back to English.
String tr(String code, String key) =>
    kExtraStrings[code]?[key] ?? kMoreStrings[code]?[key] ?? _tables[code]?[key] ?? kFillStrings[code]?[key] ?? kExtraStrings['en']![key] ?? kMoreStrings['en']![key] ?? kEn[key] ?? key;
