import 'package:flutter/material.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

/// Settings: voice input switch (off by default), a plain-words note on how a check works, clear history.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    final f = s.lang.font;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Row(children: [
            RoundBtn(Icons.arrow_back_rounded, () => Navigator.pop(context)),
            const SizedBox(width: 14),
            Text(s.t('setT'), style: head(s, 26)),
          ]),
          const SizedBox(height: 18),
          if (kVoiceBuild)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
              decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.mic_rounded, color: C.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(s.t('voiceT'), style: body(f, 18, w: FontWeight.w600))),
                  Switch(value: s.voiceOn, onChanged: s.setVoice, activeThumbColor: C.accent),
                ]),
                Text(s.t('voiceS'), style: body(f, 14.5, color: C.muted)),
                const SizedBox(height: 10),
                Text(s.t('voiceWarn'), style: body(f, 13, color: C.muted)),
              ]),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.accessibility_new_rounded, color: C.accent),
                const SizedBox(width: 12),
                Text(s.t('aT'), style: body(f, 18, w: FontWeight.w600)),
              ]),
              const SizedBox(height: 12),
              Text(s.t('aSize'), style: body(f, 15, color: C.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < 4; i++)
                  ChoiceChip(
                    label: Text(s.t('aS$i'), style: body(f, 14, color: s.textStep == i ? const Color(0xFF2A1A12) : C.text)),
                    selected: s.textStep == i,
                    selectedColor: C.accent,
                    backgroundColor: C.surface2,
                    side: BorderSide(color: C.line),
                    showCheckmark: false,
                    onSelected: (_) => s.setTextStep(i),
                  ),
              ]),
              const SizedBox(height: 6),
              _Sw(s.t('aBold'), s.boldText, s.setBold, f),
              _Sw(s.t('aContrast'), s.highContrast, s.setContrast, f),
              _Sw(s.t('aMotion'), s.reduceMotion, s.setMotion, f),
              Text(s.t('aHint'), style: body(f, 13, color: C.muted)),
            ]),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('abtT'), style: body(f, 18, w: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(s.t('abtB'), style: body(f, 14.5, color: C.muted)),
            ]),
          ),
          const SizedBox(height: 14),
          Pill(
            Row(children: [
              const Icon(Icons.delete_outline_rounded, size: 20),
              const SizedBox(width: 10),
              Text(s.t('clrH'), style: body(f, 16)),
            ]),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            onTap: () {
              s.clearHistory();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('clrD'))));
            },
          ),
        ]),
      ),
    );
  }
}

class _Sw extends StatelessWidget {
  final String label;
  final bool v;
  final ValueChanged<bool> on;
  final String font;
  const _Sw(this.label, this.v, this.on, this.font);
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: body(font, 16))),
        Switch(value: v, onChanged: on, activeThumbColor: C.accent),
      ]);
}
