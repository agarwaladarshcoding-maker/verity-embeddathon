import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = AppState();
  await s.load();
  s.applyDemo(Uri.base.queryParameters); // ?lang=ta&screen=schemes&drawer=1 (preview only)
  runApp(ChangeNotifierProvider.value(value: s, child: const VerityApp()));
}

class VerityApp extends StatelessWidget {
  const VerityApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // The system widgets (copy/paste toolbar, tooltips, back button label) follow the app language too, where Flutter
    // has that language; the rest keep English.
    final loc = Locale(s.code);
    final sysLoc = GlobalMaterialLocalizations.delegate.isSupported(loc) ? loc : const Locale('en');
    return MaterialApp(
      title: 'Verity',
      locale: sysLoc,
      supportedLocales: {const Locale('en'), sysLoc}.toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scrollBehavior: const _CalmScroll(),
      builder: (c, child) {
        final mq = MediaQuery.of(c);
        return MediaQuery(
          // Our own text-size step (Settings > Accessibility) on top of the phone's setting, slightly smaller by default.
          data: mq.copyWith(
            textScaler: TextScaler.linear(s.textScale * mq.textScaler.scale(1).clamp(0.85, 1.4)),
            boldText: s.boldText || mq.boldText,
            disableAnimations: s.reduceMotion || mq.disableAnimations,
          ),
          child: Directionality(
            textDirection: s.lang.rtl ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
        );
      },
      home: s.onboarded
          ? const Shell()
          : (s.demo['screen'] == 'name' ? const NameScreen() : const LanguageScreen()),
    );
  }
}

/// Android 12+ "stretch" overscroll blows the whole screen up when you pull past the end.
/// This keeps scrolling flat: no stretch, no glow, no bounce.
class _CalmScroll extends MaterialScrollBehavior {
  const _CalmScroll();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const ClampingScrollPhysics();
  @override
  Set<PointerDeviceKind> get dragDevices => {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.stylus};
}
