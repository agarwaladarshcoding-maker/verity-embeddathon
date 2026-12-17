import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../widgets.dart';

/// First screen. Also reused from the drawer ([fromSettings]) to change language.
class LanguageScreen extends StatelessWidget {
  final bool fromSettings;
  const LanguageScreen({super.key, this.fromSettings = false});

  @override
  Widget build(BuildContext context) {
    final s = st(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('lang'), style: head(s, 36)),
            const SizedBox(height: 6),
            Text('Choose your language', style: body('DM Sans', 17, color: C.muted)),
            const SizedBox(height: 18),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 3.1,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [for (final l in kLangs) _LangTile(l, l.code == s.code)],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Pill(
                Center(child: Text(s.t('cont'), style: body(s.lang.font, 18, w: FontWeight.w600, color: const Color(0xFF2A1A12)))),
                bg: C.accent,
                pad: const EdgeInsets.symmetric(vertical: 18),
                onTap: () {
                  if (fromSettings) {
                    Navigator.pop(context);
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const NameScreen()));
                  }
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _LangTile extends StatelessWidget {
  final Lang l;
  final bool sel;
  const _LangTile(this.l, this.sel);
  @override
  Widget build(BuildContext context) => Pill(
        Row(children: [
          Expanded(
              child: Text(l.native,
                  style: body(l.font, 18), overflow: TextOverflow.ellipsis)),
          if (sel)
            const CircleAvatar(
                radius: 12,
                backgroundColor: C.accent,
                child: Icon(Icons.check, size: 15, color: Color(0xFF2A1A12))),
        ]),
        bg: sel ? const Color(0xFF5A3A2E) : C.surface,
        border: sel ? C.accent : null,
        pad: const EdgeInsets.symmetric(horizontal: 20),
        onTap: () => st(context, listen: false).setLang(l.code),
      );
}

class NameScreen extends StatefulWidget {
  const NameScreen({super.key});
  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final ctl = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    void done() {
      s.finishOnboarding(ctl.text);
      Navigator.of(context).popUntil((r) => r.isFirst);
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [RoundBtn(Icons.arrow_back_rounded, () => Navigator.pop(context))]),
            const Spacer(),
            Text(s.t('nameQ'), style: head(s, 38)),
            const SizedBox(height: 22),
            TextField(
              controller: ctl,
              autofocus: false,
              style: body(s.lang.font, 20),
              decoration: InputDecoration(
                hintText: s.t('nameHint'),
                hintStyle: body(s.lang.font, 20, color: C.muted),
                filled: true,
                fillColor: C.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(40), borderSide: BorderSide.none),
              ),
              onSubmitted: (_) => done(),
            ),
            const Spacer(flex: 2),
            SizedBox(
              width: double.infinity,
              child: Pill(
                Center(child: Text(s.t('cont'), style: body(s.lang.font, 18, w: FontWeight.w600, color: const Color(0xFF2A1A12)))),
                bg: C.accent,
                pad: const EdgeInsets.symmetric(vertical: 18),
                onTap: done,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                  onPressed: done,
                  child: Text(s.t('skip'), style: body(s.lang.font, 16, color: C.muted))),
            ),
          ]),
        ),
      ),
    );
  }
}
