import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'check_page.dart';
import 'map_page.dart';
import 'onboarding.dart';
import 'schemes.dart';
import 'settings.dart';

enum Page { check, schemes, map }

/// App shell. Navigation lives in a left drawer (like the Claude app); there is no bottom bar.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Page page = Page.check;
  final checkKey = GlobalKey<CheckPageState>();

  @override
  void initState() {
    super.initState();
    final d = st(context, listen: false).demo; // preview params
    page = switch (d['screen']) { 'schemes' => Page.schemes, 'map' => Page.map, _ => Page.check };
    _share.setMethodCallHandler((call) async {
      if (call.method == 'shared') _onShared(call.arguments as String?);
    });
    _share.invokeMethod<String>('initial').then(_onShared).catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (d['q'] != null) checkKey.currentState?.show(d['q']!);
      if (d['drawer'] == '1') _scaffoldKey.currentState?.openDrawer();
      if (d['detail'] != null) {
        final all = st(context, listen: false).schemes;
        final i = all.indexWhere((x) => x.id == d['detail']);
        if (i >= 0) Navigator.push(context, MaterialPageRoute(builder: (_) => SchemeDetail(all[i], all, i)));
      }
    });
  }

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  static const _share = MethodChannel('in.verity/share');

  void _onShared(String? text) {
    if (text == null || text.trim().isEmpty || !mounted) return;
    setState(() => page = Page.check);
    WidgetsBinding.instance.addPostFrameCallback((_) => checkKey.currentState?.submit(text));
  }

  void go(Page p) {
    Navigator.pop(context); // close drawer
    setState(() => page = p);
  }

  void newCheck() {
    Navigator.pop(context); // close drawer
    setState(() => page = Page.check);
    WidgetsBinding.instance.addPostFrameCallback((_) => checkKey.currentState?.reset());
  }

  void openHistory(Check c) {
    Navigator.pop(context);
    setState(() => page = Page.check);
    final all = st(context, listen: false).history.where((x) => x.chat == c.chat).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    WidgetsBinding.instance
        .addPostFrameCallback((_) => checkKey.currentState?.showChat([for (final x in all) x.text], c.chat));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _SideDrawer(onGo: go, onNew: newCheck, onHistory: openHistory, page: page),
      drawerScrimColor: Colors.black54,
      body: SafeArea(
        child: Builder(
          builder: (ctx) => IndexedStack(
            index: page.index,
            children: [
              CheckPage(key: checkKey, onMap: (k) {
                st(context, listen: false).setMapKind(k, fromCheck: true);
                setState(() => page = Page.map);
              }, onNew: () {
                setState(() => page = Page.check);
                checkKey.currentState?.reset();
              }),
              const SchemesPage(),
              const MapPage(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideDrawer extends StatelessWidget {
  final void Function(Page) onGo;
  final VoidCallback onNew;
  final void Function(Check) onHistory;
  final Page page;
  const _SideDrawer(
      {required this.onGo, required this.onNew, required this.onHistory, required this.page});

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final groups = _group(s.history, s);
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.86,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(32))),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 14),
              child: Text('Verity', style: serif(34)),
            ),
            Pill(
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.add_rounded, color: Color(0xFF2A1A12)),
                const SizedBox(width: 8),
                Text(s.t('newChk'), style: body(f, 17, w: FontWeight.w600, color: const Color(0xFF2A1A12))),
              ]),
              bg: C.accent,
              pad: const EdgeInsets.symmetric(vertical: 15),
              onTap: onNew,
            ),
            const SizedBox(height: 14),
            // Home first, then the other sections.
            _NavItem(Icons.shield_outlined, s.t('nCheck'), page == Page.check, () => onGo(Page.check)),
            _NavItem(Icons.article_outlined, s.t('schT'), page == Page.schemes, () => onGo(Page.schemes)),
            _NavItem(Icons.public_rounded, s.t('casesT'), page == Page.map, () => onGo(Page.map)),
            const SizedBox(height: 10),
            Divider(color: C.line, height: 1),
            const SizedBox(height: 10),
            Expanded(
              child: groups.isEmpty
                  ? Center(
                      child: Text(s.t('saved'),
                          textAlign: TextAlign.center,
                          style: body(f, 13, color: C.muted)))
                  : ListView(padding: EdgeInsets.zero, children: [
                      for (final g in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                          child: Text(g.key, style: body(f, 14, color: C.muted)),
                        ),
                        for (final c in g.value) _HistoryRow(c, () => onHistory(c)),
                      ]
                    ]),
            ),
            Divider(color: C.line, height: 1),
            const SizedBox(height: 10),
            if (groups.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 6, right: 6),
                child: Text(s.t('saved'), style: body(f, 12, color: C.muted)),
              ),
            Row(children: [
              Expanded(
                child: Pill(
                  Row(children: [
                    const Icon(Icons.language_rounded, size: 20, color: C.text),
                    const SizedBox(width: 10),
                    Text('${s.t('langL')} · ${s.lang.native}', style: body(f, 15)),
                  ]),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const LanguageScreen(fromSettings: true)));
                  },
                ),
              ),
              const SizedBox(width: 10),
              RoundBtn(Icons.settings_outlined, () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              }),
            ]),
          ]),
        ),
      ),
    );
  }

  Map<String, List<Check>> _group(List<Check> h, AppState s) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final out = <String, List<Check>>{};
    // one row per chat: the oldest message in the chat names it
    final first = <String, Check>{};
    for (final c in h) {
      final f = first[c.chat];
      if (f == null || c.at.isBefore(f.at)) first[c.chat] = c;
    }
    final seen = <String>{};
    for (final c in h.where((x) => seen.add(x.chat)).map((x) => first[x.chat]!)) {
      final d = DateTime(c.at.year, c.at.month, c.at.day);
      final diff = today.difference(d).inDays;
      final k = diff <= 0 ? s.t('today') : diff == 1 ? s.t('yday') : s.t('l7');
      out.putIfAbsent(k, () => []).add(c);
    }
    return out;
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool sel;
  final VoidCallback onTap;
  const _NavItem(this.icon, this.label, this.sel, this.onTap);
  @override
  Widget build(BuildContext context) {
    final f = st(context).lang.font;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: sel ? C.surface2 : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(children: [
              Icon(icon, size: 22, color: sel ? C.accent : C.muted),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: body(f, 17, w: sel ? FontWeight.w600 : FontWeight.w400))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Chat name: the first few characters of the first message.
String _title(String t) {
  final one = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  return one.length <= 28 ? one : '${one.substring(0, 28).trimRight()}…';
}

class _HistoryRow extends StatelessWidget {
  final Check c;
  final VoidCallback onTap;
  const _HistoryRow(this.c, this.onTap);
  @override
  Widget build(BuildContext context) {
    final color = c.verdict == 'scam' ? C.accent : c.verdict == 'safe' ? const Color(0xFF6E9B52) : const Color(0xFF8A847B);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        child: Row(children: [
          CircleAvatar(radius: 6, backgroundColor: color),
          const SizedBox(width: 12),
          Expanded(
              child: Text(_title(c.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: body(st(context).lang.font, 16))),
        ]),
      ),
    );
  }
}
