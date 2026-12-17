import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state.dart';
import 'theme.dart';

AppState st(BuildContext c, {bool listen = true}) =>
    Provider.of<AppState>(c, listen: listen);

/// Round icon button used in every top bar.
class RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color bg, fg;
  const RoundBtn(this.icon, this.onTap,
      {super.key, this.size = 44, this.bg = C.surface2, this.fg = C.text});
  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: fg, size: size * .48)),
        ),
      );
}

class Pill extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color bg;
  final Color? border;
  final EdgeInsets pad;
  const Pill(this.child,
      {super.key,
      this.onTap,
      this.bg = C.surface2,
      this.border,
      this.pad = const EdgeInsets.symmetric(horizontal: 16, vertical: 11)});
  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        shape: StadiumBorder(side: border == null ? BorderSide.none : BorderSide(color: border!)),
        child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(padding: pad, child: child)),
      );
}

class Card2 extends StatelessWidget {
  final Widget child;
  final Color bg;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  const Card2(this.child,
      {super.key, this.bg = C.surface, this.pad = const EdgeInsets.all(18), this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onTap,
            child: Padding(padding: pad, child: child)),
      );
}

/// Headline in the editorial serif for English, the script font otherwise.
TextStyle head(AppState s, double size, {Color color = C.text}) => s.code == 'en'
    ? serif(size, color: color)
    : body(s.lang.font, size, color: color, w: FontWeight.w600, h: 1.25);

/// Top bar: menu button, title, optional trailing widgets.
class TopBar extends StatelessWidget {
  final String? title;
  final bool wordmark;
  final List<Widget> actions;
  const TopBar({super.key, this.title, this.wordmark = false, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    final s = st(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(children: [
        RoundBtn(Icons.menu_rounded, () => Scaffold.of(context).openDrawer()),
        const SizedBox(width: 12),
        Expanded(
          child: wordmark
              ? Center(child: Text('Verity', style: serif(30)))
              : Text(title ?? '', style: head(s, 26), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        ...actions,
      ]),
    );
  }
}
