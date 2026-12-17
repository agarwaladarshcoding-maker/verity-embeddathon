import 'package:flutter/material.dart';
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
    return MaterialApp(
      title: 'Verity',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, child) => Directionality(
        textDirection: s.lang.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: s.onboarded
          ? const Shell()
          : (s.demo['screen'] == 'name' ? const NameScreen() : const LanguageScreen()),
    );
  }
}
