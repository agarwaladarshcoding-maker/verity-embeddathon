import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';
import 'l10n/strings.dart';
import 'l10n/strings_d.dart';
import 'l10n/strings_f.dart';
import 'l10n/strings_g.dart';
import 'engine/checker.dart';

import 'engine/kinds.dart';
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
  final String title, source, date, place, state, kind, link;
  final double lat, lon;
  Report.fromJson(Map<String, dynamic> j)
      : title = j['title'],
        kind = scamKind(j['title'] ?? ''),
        link = j['link'] ?? '',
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
  /// Checks made in one sitting share a chat id; the chat is named after its first message.
  final String chat;
  Check(this.text, this.verdict, this.at, {String? chat}) : chat = chat ?? at.microsecondsSinceEpoch.toString();
  String get kind => scamKind(text);
  Map<String, dynamic> toJson() => {'t': text, 'v': verdict, 'a': at.toIso8601String(), 'c': chat};
  Check.fromJson(Map<String, dynamic> j)
      : text = j['t'], verdict = j['v'], at = DateTime.parse(j['a']),
        chat = j['c'] ?? DateTime.parse(j['a']).microsecondsSinceEpoch.toString();
}

class AppState extends ChangeNotifier {
  String code = 'hi';
  String name = '';
  bool onboarded = false;
  /// Voice input is off until the user turns it on in Settings.
  bool voiceOn = false;
  /// Accessibility: text size step (0 small .. 3 extra large), bold text, high contrast, reduced motion.
  int textStep = 1;
  bool boldText = false, highContrast = false, reduceMotion = false;
  static const textScales = [0.86, 0.94, 1.08, 1.25];
  double get textScale => textScales[textStep.clamp(0, 3)];
  List<Scheme> schemes = [];
  List<Report> reports = [];
  List<Check> history = [];
  /// Scam kind the map is filtered to; fromCheck is true when it came from a result card.
  String? mapKind;
  bool mapFromCheck = false;
  void setMapKind(String? k, {bool fromCheck = false}) { mapKind = k; mapFromCheck = fromCheck; notifyListeners(); }
  SharedPreferences? _p;
  Checker? checker;

  Lang get lang => langOf(code);
  String t(String key) => tr(code, key);
  String rs(String key, {String lng = ''}) =>
      (kResultStrings[lng.isEmpty ? code : lng]?[key]) ??
      (kResultExtra[lng.isEmpty ? code : lng]?[key]) ??
      (kMoreStrings[lng.isEmpty ? code : lng]?[key]) ??
      kMoreStrings['en']![key] ??
      kResultStrings['en']![key] ?? key;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    code = _p!.getString('lang') ?? 'hi';
    name = _p!.getString('name') ?? '';
    onboarded = _p!.getBool('onboarded') ?? false;
    voiceOn = _p!.getBool('voice') ?? false;
    textStep = _p!.getInt('textStep') ?? 1;
    boldText = _p!.getBool('bold') ?? false;
    highContrast = _p!.getBool('hc') ?? false;
    reduceMotion = _p!.getBool('rm') ?? false;
    C.highContrast = highContrast;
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

  void setTextStep(int v) { textStep = v; _p?.setInt('textStep', v); notifyListeners(); }
  void setBold(bool v) { boldText = v; _p?.setBool('bold', v); notifyListeners(); }
  void setContrast(bool v) { highContrast = v; C.highContrast = v; _p?.setBool('hc', v); notifyListeners(); }
  void setMotion(bool v) { reduceMotion = v; _p?.setBool('rm', v); notifyListeners(); }

  /// News reports per state, optionally only one scam kind. The map colours states by this.
  Map<String, int> stateCounts({String? kind}) {
    final m = <String, int>{};
    for (final r in reports) {
      if (r.state.isEmpty || (kind != null && r.kind != kind)) continue;
      m[r.state] = (m[r.state] ?? 0) + 1;
    }
    return m;
  }

  /// Scam kinds ordered by how many news reports there are.
  List<MapEntry<String, int>> commonKinds() {
    final m = <String, int>{};
    for (final r in reports) { m[r.kind] = (m[r.kind] ?? 0) + 1; }
    // "other" goes last: the named kinds are the useful ones
    return m.entries.toList()
      ..sort((a, b) => a.key == 'other' ? 1 : b.key == 'other' ? -1 : b.value.compareTo(a.value));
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
