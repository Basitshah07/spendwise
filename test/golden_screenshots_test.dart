// Golden screenshot tests — renders the REAL SpendWise app (real widgets,
// real SQLite database via FFI, real Pakistani demo data in PKR) at phone
// size and captures every main screen as a PNG under test/goldens/.
//
// Regenerate with:  flutter test --update-goldens test/golden_screenshots_test.dart
// (On Linux the FFI SQLite loader needs libsqlite3.so — install
// libsqlite3-dev or symlink libsqlite3.so.0 and set LD_LIBRARY_PATH.)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/providers/app_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Loads real Roboto + MaterialIcons fonts so golden PNGs show proper text
/// and icons instead of Ahem placeholder boxes. The app's 'Space Grotesk'
/// and 'Inter' families are mapped onto Roboto weights for the render.
Future<void> _loadFonts() async {
  final candidates = <String>[
    '../.tooling/flutter/bin/cache/artifacts/material_fonts',
    '/home/hatch/workspace/.tooling/flutter/bin/cache/artifacts/material_fonts',
  ];
  String? dir;
  for (final c in candidates) {
    if (Directory(c).existsSync()) {
      dir = c;
      break;
    }
  }
  if (dir == null) return; // fall back to default test font

  Future<ByteData> bytes(String name) async {
    final data = await File('$dir/$name').readAsBytes();
    return ByteData.view(Uint8List.fromList(data).buffer);
  }

  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(bytes(f));
    }
    await loader.load();
  }

  await family('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await family('Inter', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await family('Space Grotesk', [
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await family('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// Pumps in small steps so route transitions, animated counters, progress
/// bars and fl_chart animations all reach their final state.
Future<void> _pumpFor(WidgetTester tester, int milliseconds) async {
  var elapsed = 0;
  while (elapsed < milliseconds) {
    await tester.pump(const Duration(milliseconds: 100));
    elapsed += 100;
  }
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412 * 2, 915 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<AppProvider> _providerWithDemoData(
  WidgetTester tester, {
  required bool onboardingDone,
}) async {
  SharedPreferences.setMockInitialValues({
    'userName': 'Basit Shah',
    'email': '',
    'currency': 'PKR',
    'themeMode': 'dark',
    'notifications': true,
    'onboardingDone': onboardingDone,
    'demoLoaded': true,
    'hideBalance': false,
  });
  final provider = AppProvider();
  // Real SQLite I/O must run outside the fake-async test zone.
  await tester.runAsync(() async {
    await provider.init();
    await provider.resetDemoData(); // clear + seed Pakistani PKR demo data
  });
  return provider;
}

Future<void> _pumpApp(WidgetTester tester, AppProvider provider) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AppProvider>.value(
      value: provider,
      child: const SpendWiseApp(),
    ),
  );
  // Splash shows for 2s, then route transition + screen animations.
  await _pumpFor(tester, 3400);
}

Future<void> _capture(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

Future<void> _tapNav(WidgetTester tester, String label) async {
  // Bottom-nav labels are built after the body, so .last is the nav item.
  await tester.tap(find.text(label).last);
  await _pumpFor(tester, 1400);
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFonts();
  });

  // Demo data is date-relative, so pixel goldens only match on the day they
  // were captured. Run these explicitly with --update-goldens to (re)capture
  // screenshots; normal `flutter test` skips them instead of failing.
  testWidgets('golden screenshots — main screens with demo data',
      skip: !autoUpdateGoldenFiles, (tester) async {
    _phoneSize(tester);
    final provider = await _providerWithDemoData(tester, onboardingDone: true);
    await _pumpApp(tester, provider);

    // 01 — Dashboard
    expect(find.textContaining('PKR'), findsWidgets);
    await _capture(tester, '01-dashboard');

    // 02 — Transactions
    await _tapNav(tester, 'Transactions');
    await _capture(tester, '02-transactions');

    // 03 — Add Transaction (via the + FAB, like a user)
    await tester.tap(find.byType(FloatingActionButton));
    await _pumpFor(tester, 1400);
    await _capture(tester, '03-add-transaction');
    await tester.pageBack();
    await _pumpFor(tester, 900);

    // 04 — Analytics
    await _tapNav(tester, 'Analytics');
    await _capture(tester, '04-analytics');

    // 05 — Budgets
    await _tapNav(tester, 'Budgets');
    await _capture(tester, '05-budgets');

    // 06 — Savings Goals (segmented tab inside Budgets)
    await tester.tap(find.text('Savings Goals').first);
    await _pumpFor(tester, 1400);
    await _capture(tester, '06-savings');

    // 07 — Profile
    await _tapNav(tester, 'Profile');
    await _capture(tester, '07-profile');
  });

  testWidgets('golden screenshot — onboarding first page',
      skip: !autoUpdateGoldenFiles, (tester) async {
    _phoneSize(tester);
    final provider = await _providerWithDemoData(tester, onboardingDone: false);
    await _pumpApp(tester, provider);

    expect(find.text('Understand Your Money'), findsOneWidget);
    await _capture(tester, '08-onboarding');
  });
}
