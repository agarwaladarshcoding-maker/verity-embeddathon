import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../engine/verdict.dart';
import '../l10n/strings.dart';
import '../engine/kinds.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../voice.dart';
import 'schemes.dart';

class _Turn {
  final String text;
  /// Language the screen was in when this check was made. The answer card keeps it, so changing the app language later
  /// changes the screens and settings but not the conversation already on screen.
  final String lang;
  Verdict? verdict; // null while the check is running
  _Turn(this.text, this.lang);
}

/// Home screen: ask box plus the running thread of checks.
class CheckPage extends StatefulWidget {
  final VoidCallback onNew;
  final void Function(String kind) onMap;
  const CheckPage({super.key, required this.onNew, required this.onMap});
  @override
  State<CheckPage> createState() => CheckPageState();
}

class CheckPageState extends State<CheckPage> {
  final ctl = TextEditingController();
  final scroll = ScrollController();
  final turns = <_Turn>[];
  final _voice = Voice();
  bool _listening = false;

  /// All checks made before "new check" belong to one chat, named after the first message.
  String? _chat;

  void reset() => setState(() {
        _chat = null;
        turns.clear();
        ctl.clear();
      });

  /// Re-opens a past check from the drawer history (re-runs it: results are not stored).
  void show(String text) => showChat([text], null);

  /// Re-opens a saved chat: every message in it is checked again, in order.
  void showChat(List<String> texts, String? chat) {
    _fromHistory = true;
    _chat = chat;
    setState(() => turns..clear()..addAll(texts.map((x) => _Turn(x, st(context).code))));
    for (final t in List.of(turns)) {
      _run(t);
    }
  }

  Future<void> _run(_Turn t) async {
    final s = st(context, listen: false);
    final v = await s.runCheck(t.text);
    if (!mounted) return;
    setState(() => t.verdict = v);
    final isNew = !s.history.any((c) => c.text == t.text && DateTime.now().difference(c.at).inSeconds < 5);
    if (isNew && !_fromHistory) {
      _chat ??= DateTime.now().microsecondsSinceEpoch.toString();
      s.addCheck(Check(t.text, v.v == V.scam || v.v == V.distorted ? 'scam' : v.v == V.verified ? 'safe' : 'unsure', DateTime.now(), chat: _chat));
    }
    _fromHistory = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  bool _fromHistory = false;

  /// Checks text handed in from outside (Android share sheet).
  void submit(String text) {
    ctl.text = text.trim();
    send();
  }

  void send() {
    final text = ctl.text.trim();
    if (text.isEmpty) return;
    final t = _Turn(text, st(context).code);
    setState(() {
      turns.add(t);
      ctl.clear();
    });
    _run(t);
  }

  Future<void> toggleMic() async {
    final s = st(context, listen: false);
    void say(String k) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t(k))));
    if (_listening) {
      await _voice.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final base = ctl.text.isEmpty ? '' : '${ctl.text.trim()} ';
    final r = await _voice.start(s.code, (text, _) {
      if (mounted) ctl.text = '$base$text';
    }, () {
      if (mounted) setState(() => _listening = false);
    });
    if (!mounted) return;
    if (r == VoiceStart.ok) {
      setState(() => _listening = true);
    } else {
      say(r == VoiceStart.denied ? 'voiceDenied' : 'voiceNo');
    }
  }

  Future<void> pasteClip() async {
    final d = await Clipboard.getData('text/plain');
    if (d?.text != null) ctl.text = d!.text!;
  }

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    final empty = turns.isEmpty;
    return Column(children: [
      Builder(
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(children: [
            RoundBtn(Icons.menu_rounded, () => Scaffold.of(ctx).openDrawer()),
            Expanded(child: Center(child: Text('Verity', style: serif(30)))),
            Pill(Text(s.lang.native, style: body(f, 15)),
                pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                onTap: () => Scaffold.of(ctx).openDrawer()),
            const SizedBox(width: 8),
            RoundBtn(Icons.edit_outlined, widget.onNew),
          ]),
        ),
      ),
      Expanded(
        child: empty
            ? _Hero(onChip: (t) => ctl.text = t)
            : ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [for (final t in turns) _TurnView(t, widget.onMap)],
              ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Column(children: [
          Container(
            decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: C.line),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
            child: Column(children: [
              TextField(
                controller: ctl,
                minLines: 1,
                maxLines: 4,
                style: body(f, 18),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: s.t('hint'),
                  hintStyle: body(f, 18, color: C.muted),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Pill(
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.content_paste_rounded, size: 18),
                    const SizedBox(width: 8),
                    Text(s.t('paste'), style: body(f, 15)),
                  ]),
                  bg: Colors.transparent,
                  border: C.line,
                  pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  onTap: pasteClip,
                ),
                const SizedBox(width: 10),
                if (kVoiceBuild && s.voiceOn) ...[
                  RoundBtn(_listening ? Icons.stop_rounded : Icons.mic_rounded, toggleMic,
                      bg: _listening ? C.accent : C.surface2, fg: _listening ? const Color(0xFF2A1A12) : C.text),
                  if (_listening) ...[
                    const SizedBox(width: 10),
                    Flexible(child: Text(s.t('listen'), style: body(f, 13, color: C.accent), overflow: TextOverflow.ellipsis)),
                  ],
                ],
                const Spacer(),
                RoundBtn(Icons.send_rounded, send, bg: C.accent, fg: const Color(0xFF2A1A12)),
              ]),
            ]),
          ),
          const SizedBox(height: 8),
          Text(s.t('disc'),
              textAlign: TextAlign.center, style: body(f, 12.5, color: C.muted)),
        ]),
      ),
    ]);
  }
}

class _Hero extends StatelessWidget {
  final void Function(String) onChip;
  const _Hero({required this.onChip});
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * .55),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(height: 24),
          ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/logo/verity.png', width: 84, height: 84)),
          const SizedBox(height: 22),
          Text(s.t('askT'), textAlign: TextAlign.center, style: head(s, 32)),
          const SizedBox(height: 12),
          Text(s.t('askS'), textAlign: TextAlign.center, style: body(f, 16, color: C.muted)),
          const SizedBox(height: 26),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            for (final k in ['c1', 'c2', 'c3'])
              Pill(Text(s.t(k), style: body(f, 14.5)),
                  onTap: () => onChip(s.t(k)),
                  pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
          ]),
        ]),
      ),
    );
  }
}

class _TurnView extends StatelessWidget {
  final _Turn t;
  final void Function(String kind) onMap;
  const _TurnView(this.t, this.onMap);

  static const _banner = {
    V.scam: (Color(0xFF8E4A3A), Icons.gpp_maybe_rounded, 'vScam'),
    V.distorted: (Color(0xFF7A5A2E), Icons.rule_rounded, 'vDist'),
    V.verified: (C.green, Icons.verified_rounded, 'vSafe'),
    V.cant: (C.surface2, Icons.help_outline_rounded, 'vCant'),
    V.grievance: (Color(0xFF4A4F3A), Icons.support_agent_rounded, 'vGriev'),
  };

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final lc = t.lang; // the card stays in the language it was made in
    final f = langOf(lc).font;
    final v = t.verdict;
    final bubble = _Bubble(t.text, f);
    if (v == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        bubble,
        const SizedBox(height: 18),
        const Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: C.accent))),
        const SizedBox(height: 18),
      ]);
    }
    final (bg, icon, key) = _banner[v.v]!;
    String line(String code, String k) => (k == 'vScam' ? tr(code, 'vScam') : s.rs(k, lng: code))
        .replaceAll('{a}', _inr(v.amountClaimed))
        .replaceAll('{b}', _inr(v.amountOfficial));
    final scheme = s.schemeById(v.schemeId);
    final channel = s.channel(v.channelId);
    final fake = s.fake(v.fakeId);
    final showChannel = v.v == V.grievance || v.v == V.scam;

    Widget twoLines(String k, {double size = 17, Color? enColor}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line(lc, k), style: body(f, size)),
            if (lc != 'en') Text(line("en", k), style: body("DM Sans", 14, color: enColor ?? C.muted)),
          ],
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      bubble,
      const SizedBox(height: 14),
      Card2(
        pad: const EdgeInsets.all(14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(40)),
            child: Row(children: [
              CircleAvatar(radius: 24, backgroundColor: const Color(0xFFF3D9CC), child: Icon(icon, color: bg == C.surface2 ? C.accentDeep : bg, size: 28)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(line(lc, key), style: lc == 'en' ? serif(20) : body(f, 20, w: FontWeight.w600, h: 1.25)),
                if (lc != 'en') Text(line('en', key), style: body('DM Sans', 14, color: const Color(0xFFE6CFC4))),
              ])),
            ]),
          ),
          if (!(v.v == V.grievance && v.reasons.length == 1 && v.reasons.first == 'rNone')) ...[
          const SizedBox(height: 16),
          Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: Text(tr(lc, 'why'), style: lc == 'en' ? serif(20) : body(f, 20, w: FontWeight.w600, h: 1.25))),
          const SizedBox(height: 8),
          for (final k in v.reasons)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(children: [
                CircleAvatar(radius: 24, backgroundColor: C.surface2, child: Icon(_icon(k), size: 24)),
                const SizedBox(width: 14),
                Expanded(child: twoLines(k)),
              ]),
            ),
          ],
          if (v.limited)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
              child: Row(children: [
                Icon(Icons.cloud_off_rounded, size: 18, color: C.muted),
                const SizedBox(width: 8),
                Expanded(child: Text(s.rs('offline', lng: lc), style: body(f, 13, color: C.muted))),
              ]),
            ),
          if (scheme != null) ...[
            const SizedBox(height: 10),
            _InfoCard(
              Icons.account_balance_rounded,
              '${s.rs('officialS', lng: lc)}: ${schemeTitle(scheme, s)}',
              scheme.domains.isEmpty ? null : scheme.domains.first,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchemeDetail(scheme, [scheme], 0))),
            ),
          ],
          if (fake != null) ...[
            const SizedBox(height: 10),
            _InfoCard(Icons.fact_check_rounded, (fake['title'] as String), fake['site'] as String?,
                () => launchUrl(Uri.parse(fake['link'] as String))),
          ],
          if (showChannel && channel != null) ...[
            const SizedBox(height: 10),
            _InfoCard(Icons.support_agent_rounded, channel['name'] as String,
                [channel['phone'], channel['portal']].whereType<String>().join('  ·  '), () {
              final phone = channel['phone'] as String?;
              final portal = channel['portal'] as String?;
              if (phone != null) {
                launchUrl(Uri.parse('tel:$phone'));
              } else if (portal != null) {
                launchUrl(Uri.parse(portal));
              }
            }),
          ],
          if (v.v == V.scam || v.v == V.distorted) ...[
            () {
              final kind = scamKind(t.text);
              final n = s.stateCounts(kind: kind).length;
              if (n == 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _InfoCard(Icons.map_rounded, tr(lc, 'mapSeen').replaceAll('{n}', '$n'), tr(lc, 'k_$kind'), () => onMap(kind)),
              );
            }(),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (v.v == V.scam || v.v == V.distorted || (v.v == V.grievance && v.channelId == 'c-cyber'))
              _Action(Icons.call_rounded, tr(lc, 'call'), () => launchUrl(Uri.parse('tel:1930'))),
            if (scheme != null)
              _Action(Icons.description_rounded, tr(lc, 'scheme'),
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchemeDetail(scheme, [scheme], 0)))),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
    ]);
  }

  static String _inr(int? n) {
    if (n == null) return '';
    final s = n.toString();
    if (s.length <= 3) return s;
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},${s.substring(s.length - 3)}';
  }

  IconData _icon(String k) => switch (k) {
        'rMoney' => Icons.payments_outlined,
        'rAmount' => Icons.currency_rupee_rounded,
        'rLink' => Icons.link_rounded,
        'rUrgent' => Icons.timer_outlined,
        'rOtp' => Icons.password_rounded,
        'rApk' => Icons.install_mobile_rounded,
        'rPrize' => Icons.emoji_events_outlined,
        'rReturn' => Icons.trending_up_rounded,
        'rScamLike' => Icons.report_gmailerrorred_rounded,
        'rFake' => Icons.fact_check_outlined,
        'rShort' => Icons.short_text_rounded,
        _ => Icons.check_rounded,
      };
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  const _InfoCard(this.icon, this.title, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) {
    final f = st(context).lang.font;
    return Card2(
      bg: C.surface2,
      pad: const EdgeInsets.all(12),
      onTap: onTap,
      Row(children: [
        CircleAvatar(radius: 26, backgroundColor: C.surface, child: Icon(icon)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: body(f, 16, w: FontWeight.w600)),
          if (sub != null && sub!.isNotEmpty) Text(sub!, style: body('DM Sans', 14, color: C.muted)),
        ])),
        Icon(Icons.chevron_right_rounded, color: C.muted),
      ]),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => Pill(
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 19),
          const SizedBox(width: 8),
          Text(label, style: body(st(context).lang.font, 15)),
        ]),
        onTap: onTap,
      );
}

/// The user's message. A long forward is folded to a few lines so the verdict stays on screen; tap to unfold.
class _Bubble extends StatefulWidget {
  final String text, font;
  const _Bubble(this.text, this.font);
  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  bool open = false;
  static const _fold = 6;
  @override
  Widget build(BuildContext context) {
    final long = widget.text.length > 220 || '\n'.allMatches(widget.text).length >= _fold;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: GestureDetector(
        onTap: long ? () => setState(() => open = !open) : null,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(color: const Color(0xFF5C4A3E), borderRadius: BorderRadius.circular(26)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(widget.text,
                maxLines: long && !open ? _fold : null,
                overflow: long && !open ? TextOverflow.ellipsis : TextOverflow.visible,
                style: body(widget.font, 17)),
            if (long) Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 22, color: C.muted),
          ]),
        ),
      ),
    );
  }
}
