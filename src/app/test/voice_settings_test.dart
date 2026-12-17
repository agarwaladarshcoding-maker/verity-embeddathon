import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:verity/main.dart';
import 'package:verity/screens/settings.dart';
import 'package:verity/state.dart';

Future<AppState> boot(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({'onboarded': true, 'lang': 'en'});
  GoogleFonts.config.allowRuntimeFetching = false;
  final s = AppState();
  await t.runAsync(() => s.load());
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('voice is off by default, the mic is hidden, Settings switch turns it on and off', (t) async {
    final s = await boot(t);
    expect(s.voiceOn, isFalse, reason: 'voice must be off until the user turns it on');
    await t.pumpWidget(ChangeNotifierProvider.value(value: s, child: const VerityApp()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.mic_rounded), findsNothing);

    // open Settings and flip the switch
    await t.pumpWidget(ChangeNotifierProvider.value(value: s, child: const MaterialApp(home: SettingsScreen())));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(Switch), findsNWidgets(4)); // voice + three accessibility switches
    expect(tester(t).value, isFalse);
    await t.tap(find.byType(Switch).first);
    await t.pump();
    expect(s.voiceOn, isTrue);

    // back on the check page the mic is there
    await t.pumpWidget(ChangeNotifierProvider.value(value: s, child: const VerityApp()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

    // and off again
    s.setVoice(false);
    await t.pump();
    expect(find.byIcon(Icons.mic_rounded), findsNothing);
  });

  testWidgets('the setting is remembered', (t) async {
    final s = await boot(t);
    s.setVoice(true);
    final again = AppState();
    await t.runAsync(() => again.load());
    expect(again.voiceOn, isTrue);
  });
}

Switch tester(WidgetTester t) => t.widget<Switch>(find.byType(Switch).first);
