// Drives the real app on a simulator/emulator to capture Play Store /
// App Store style screenshots. Screenshots are written straight to the
// app's documents directory (not via IntegrationTestWidgetsFlutterBinding's
// screenshot channel, which needs a custom driver) so a CI script can pull
// them out afterwards with `simctl get_app_container` / `adb pull`.
//
// Each step is wrapped so one failed step (backend down, Turnstile not
// resolving, etc.) doesn't prevent the remaining screens from being
// captured.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:bilSend/main.dart' as app;

// Passed in via --dart-define from Codemagic's encrypted environment
// variables (see codemagic.yaml) -- never hardcode real credentials here,
// this file is committed to the repo.
const String _testEmail = String.fromEnvironment('SCREENSHOT_TEST_EMAIL');
const String _testPassword = String.fromEnvironment('SCREENSHOT_TEST_PASSWORD');

Future<void> shoot(WidgetTester tester, String name) async {
  try {
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    final dir = await getApplicationDocumentsDirectory();
    final shotsDir = Directory('${dir.path}/screenshots');
    if (!shotsDir.existsSync()) shotsDir.createSync(recursive: true);

    final boundary = tester.binding.rootElement!.renderObject as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${shotsDir.path}/$name.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    // ignore: avoid_print
    print('Saved screenshot: ${file.path}');
  } catch (e) {
    // ignore: avoid_print
    print('Failed to capture "$name": $e');
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture store screenshots', (tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 6));

    // Splash screen holds for ~2s then routes to Login (fresh install, no
    // saved session) or Home (if one somehow already exists).
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    try {
      final emailField = find.byType(TextFormField).first;
      if (tester.any(emailField)) {
        await tester.enterText(emailField, _testEmail);
        await tester.pumpAndSettle();
        final passwordField = find.byType(TextFormField).at(1);
        await tester.enterText(passwordField, _testPassword);
        await tester.pumpAndSettle();

        await shoot(tester, '01_login');

        // Give the Turnstile widget time to resolve before submitting.
        await tester.pump(const Duration(seconds: 6));

        final loginButton = find.text('Log in');
        if (tester.any(loginButton)) {
          await tester.tap(loginButton);
          await tester.pumpAndSettle(const Duration(seconds: 10));
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Login step failed: $e');
    }

    await shoot(tester, '02_home');

    try {
      final sendButton = find.text('Send payment proof');
      if (tester.any(sendButton)) {
        await tester.tap(sendButton);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        await shoot(tester, '03_send_money');

        final closeIcon = find.byIcon(Icons.close);
        if (tester.any(closeIcon)) {
          await tester.tap(closeIcon.first);
          await tester.pumpAndSettle(const Duration(seconds: 2));
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Send money step failed: $e');
    }

    try {
      final activityTab = find.text('Activity');
      if (tester.any(activityTab)) {
        await tester.tap(activityTab);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        final completedToggle = find.text('Completed');
        if (tester.any(completedToggle)) {
          await tester.tap(completedToggle);
          await tester.pumpAndSettle(const Duration(seconds: 2));
        }
        await shoot(tester, '04_activity');
      }
    } catch (e) {
      // ignore: avoid_print
      print('Activity step failed: $e');
    }

    try {
      final profileTab = find.text('Profile');
      if (tester.any(profileTab)) {
        await tester.tap(profileTab);
        await tester.pumpAndSettle(const Duration(seconds: 2));
        await shoot(tester, '05_profile');
      }
    } catch (e) {
      // ignore: avoid_print
      print('Profile step failed: $e');
    }

    try {
      final homeTab = find.text('Home');
      if (tester.any(homeTab)) {
        await tester.tap(homeTab);
        await tester.pumpAndSettle(const Duration(seconds: 2));
      }

      final menuIcon = find.byIcon(Icons.menu);
      if (tester.any(menuIcon)) {
        await tester.tap(menuIcon.first);
        await tester.pumpAndSettle(const Duration(seconds: 1));

        final guideTile = find.text('How BilSend works');
        if (tester.any(guideTile)) {
          await tester.tap(guideTile);
          await tester.pumpAndSettle(const Duration(seconds: 2));
          await shoot(tester, '06_guide');
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Guide step failed: $e');
    }
  });
}
