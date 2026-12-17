import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/strings.dart';
import 'l10n/strings_d.dart';
import 'l10n/strings_f.dart';
import 'engine/checker.dart';
import 'engine/verdict.dart';

class Scheme {
  final String id, name, bucket, level, state, benefit, eligibility, documents, url;
  final List<String> aliases, domains, neverAsks;
  final List<int> amounts;
  Scheme.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'],
        bucket = j['bucket'] ?? '',
        level = j['level'] ?? '',
        state = j['state'] ?? '',
        benefit = j['benefit'] ?? '',
        eligibility = j['eligibility'] ?? '',
        documents = j['documents'] ?? '',
        url = j['official_url'] ?? '',
        aliases = List<String>.from(j['aliases'] ?? []),
        domains = List<String>.from(j['domains'] ?? []),
        neverAsks = List<String>.from(j['never_asks'] ?? []),
        amounts = List<int>.from((j['amounts_inr'] ?? []).map((e) => (e as num).toInt()));
}

class Report {
  final String title, source, date, place, state;
  final double lat, lon;
  Report.fromJson(Map<String, dynamic> j)
      : title = j['title'],
        source = j['source'] ?? '',
        date = j['date'] ?? '',
        place = j['place'] ?? '',
        state = j['state'] ?? '',
        lat = (j['lat'] as num).toDouble(),
        lon = (j['lon'] as num).toDouble();
}

/// One past check. verdict: scam | safe | unsure.
class Check {
  final String text, verdict;
  final DateTime at;
  Check(this.text, this.verdict, this.at);
  Map<String, dynamic> toJson() => {'t': text, 'v': verdict, 'a': at.toIso8601String()};
  Check.fromJson(Map<String, dynamic> j)
      : text = j['t'], verdict = j['v'], at = DateTime.parse(j['a']);
}

class AppState extends ChangeNotifier {
  String code = 'hi';
  String name = '';
  bool onboarded = false;
  /// Voice input is off until the user turns it on in Settings.
  bool voiceOn = false;
  List<Scheme> schemes = [];
  List<Report> reports = [];
  List<Check> history = [];
  SharedPreferences? _p;
  Checker? checker;

  Lang get lang => langOf(code);
  String t(String key) => tr(code, key);
  String rs(String key, {String lng = ''}) =>
      (kResultStrings[lng.isEmpty ? code : lng]?[key]) ??
      (kResultExtra[lng.isEmpty ? code : lng]?[key]) ??
      kResultStrings['en']![key] ?? key;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    code = _p!.getString('lang') ?? 'hi';
    name = _p!.getString('name') ?? '';
    onboarded = _p!.getBool('onboarded') ?? false;
    voiceOn = _p!.getBool('voice') ?? false;
    history = (_p!.getStringList('history') ?? [])
        .map((s) => Check.fromJson(jsonDecode(s)))
        .toList();
    Future<List<dynamic>> read(String f, String key) async =>
        (jsonDecode(await rootBundle.loadString('assets/data/$f'))[key] as List);
    schemes = [
      ...(await read('schemes.json', 'schemes')),
      ...(await read('schemes_handadded.json', 'schemes')),
    ].map((e) => Scheme.fromJson(e)).toList();
    reports = (await read('news_reports.json', 'reports'))
        .map((e) => Report.fromJson(e))
        .toList();
    checker = await Checker.load();
    notifyListeners();
  }

  Scheme? schemeById(String? id) {
    if (id == null) return null;
    final i = schemes.lastIndexWhere((x) => x.id == id); // hand-added records come last and win
    return i < 0 ? null : schemes[i];
  }

  Future<Verdict> runCheck(String text) => checker!.check(text);

  /// Schemes matching a described need (Param 2), or null when offline.
  Future<List<Scheme>?> findSchemes(String text) async {
    final ids = await checker?.findSchemes(text);
    return ids?.map(schemeById).whereType<Scheme>().toList();
  }

  /// Registry records the result card needs besides schemes.
  Map<String, dynamic>? channel(String? id) => id == null ? null : checker?.corpus.channels[id];
  Map<String, dynamic>? fake(String? id) => id == null ? null : checker?.corpus.fakes[id];

  /// Preview helper: URL params preset language/screen so screens can be captured without tapping.
  Map<String, String> demo = {};
  void applyDemo(Map<String, String> q) {
    demo = q;
    if (q['lang'] != null) code = q['lang']!;
    if (q['screen'] == 'lang' || q['screen'] == 'name') {
      onboarded = false;
    } else if (q.isNotEmpty) {
      onboarded = true;
    }
    if (q['q'] != null && history.isEmpty) {
      history = [
        Check('PM Kisan के 12000 मिलेंगे, 200 फीस भरो, लिंक: pmkisan-apply.in', 'scam', DateTime.now()),
        Check('5000 भेजो 10000 वापस पाओ', 'scam', DateTime.now().subtract(const Duration(days: 1))),
        Check('अटल पेंशन कितना जमा करना होगा', 'safe', DateTime.now().subtract(const Duration(days: 1))),
        Check('लाडली दीदी योजना 3000 रुपये', 'unsure', DateTime.now().subtract(const Duration(days: 4))),
        Check('मुद्रा लोन प्रोसेसिंग फीस भरो', 'scam', DateTime.now().subtract(const Duration(days: 5))),
      ];
    }
  }

  void setLang(String c) {
    code = c;
    _p?.setString('lang', c);
    notifyListeners();
  }

  void setVoice(bool on) {
    voiceOn = on;
    _p?.setBool('voice', on);
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    _p?.remove('history');
    notifyListeners();
  }

  void finishOnboarding(String n) {
    name = n.trim();
    onboarded = true;
    _p?.setString('name', name);
    _p?.setBool('onboarded', true);
    notifyListeners();
  }

  void addCheck(Check c) {
    history.insert(0, c);
    _p?.setStringList('history', history.map((e) => jsonEncode(e.toJson())).toList());
    notifyListeners();
  }
}
