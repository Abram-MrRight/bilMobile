// Drives the real app on a simulator/emulator to capture Play Store /
// App Store style screenshots.
//
// Screenshots are base64-encoded and printed to stdout between marker
// lines rather than written to the app's sandboxed filesystem --
// `flutter test -d <device>` uninstalls the app (deleting its container)
// as soon as the test finishes, which races any attempt to `simctl
// get_app_container`/`adb pull` the files out afterwards. Printing to
// stdout sidesteps that entirely since the CI script already captures it
// live. See codemagic.yaml for the extraction step.
//
// Each step is wrapped so one failed step (backend down, Turnstile not
// resolving, etc.) doesn't prevent the remaining screens from being
// captured.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';

import 'package:bilSend/features/auth/login/login_controller.dart';
import 'package:bilSend/main.dart' as app;

// Passed in via --dart-define from Codemagic's encrypted environment
// variables (see codemagic.yaml) -- never hardcode real credentials here,
// this file is committed to the repo.
const String _testEmail = String.fromEnvironment('SCREENSHOT_TEST_EMAIL');
const String _testPassword = String.fromEnvironment('SCREENSHOT_TEST_PASSWORD');

Future<void> shoot(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  try {
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    final bytes = await binding.takeScreenshot(name);
    final b64 = base64Encode(bytes);
    // ignore: avoid_print
    print('===SCREENSHOT_BEGIN:$name===');
    const chunkSize = 4000;
    for (var i = 0; i < b64.length; i += chunkSize) {
      final end = (i + chunkSize < b64.length) ? i + chunkSize : b64.length;
      // ignore: avoid_print
      print(b64.substring(i, end));
    }
    // ignore: avoid_print
    print('===SCREENSHOT_END:$name===');
  } catch (e) {
    // ignore: avoid_print
    print('Failed to capture "$name": $e');
  }
}

/// Taps [finder], retrying a few times with growing waits -- a transient
/// loading overlay (EasyLoading, a route transition, Turnstile's own
/// spinner) can otherwise absorb the first tap and leave navigation stuck.
Future<bool> tapWhenReady(WidgetTester tester, Finder finder, {int attempts = 2}) async {
  if (!tester.any(finder)) return false;
  for (var i = 0; i < attempts; i++) {
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(finder.first, warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }
  return true;
}

/// Invokes an ElevatedButton's onPressed directly instead of simulating a
/// tap -- something in this test harness' render tree (an overlay/route
/// transition artifact) was swallowing real tap gestures before they ever
/// reached the button, leaving LoginController untouched
/// (isLoading/errorMessage both at their initial values). Calling the
/// callback directly sidesteps hit-testing entirely for this one critical,
/// everything-downstream-depends-on-it step.
Future<bool> invokeButton(WidgetTester tester, String label) async {
  final finder = find.widgetWithText(ElevatedButton, label);
  if (!tester.any(finder)) return false;
  final button = tester.widget<ElevatedButton>(finder.first);
  if (button.onPressed == null) return false;
  button.onPressed!();
  await tester.pumpAndSettle(const Duration(seconds: 2));
  return true;
}

/// Prints every currently-rendered Text widget's string to stdout --
/// cheap way to see an error/toast message in the CI log without another
/// screenshot download round-trip.
void dumpVisibleText(WidgetTester tester, String label) {
  final strings = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .where((s) => s.trim().isNotEmpty)
      .toSet()
      .join(' | ');
  // ignore: avoid_print
  print('DEBUG[$label] visible text: $strings');
}

/// Reads LoginController's error/loading state directly -- GetX's
/// Get.snackbar (used to surface login errors in the UI) doesn't reliably
/// find an Overlay in this test harness, so the actual failure reason
/// never reaches the screen. This bypasses that entirely.
void dumpLoginControllerState(String label) {
  try {
    if (Get.isRegistered<LoginController>()) {
      final c = Get.find<LoginController>();
      // ignore: avoid_print
      print('DEBUG[$label] LoginController: isLoading=${c.isLoading.value}, '
          'errorMessage="${c.errorMessage.value}"');
    } else {
      // ignore: avoid_print
      print('DEBUG[$label] LoginController not registered');
    }
  } catch (e) {
    // ignore: avoid_print
    print('DEBUG[$label] could not read LoginController: $e');
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture store screenshots', (tester) async {
    // GetX's Get.snackbar (used by LoginController to surface login
    // errors) doesn't reliably find an Overlay in this test harness and
    // throws asynchronously, which would otherwise abort the whole test
    // before any later screens get captured. Route any such stray async
    // error to a log line instead of letting it kill the test.
    await runZonedGuarded(() => _run(tester, binding), (error, stack) {
      // ignore: avoid_print
      print('Caught stray async error (continuing): $error');
    });
  });
}

Future<void> _run(WidgetTester tester, IntegrationTestWidgetsFlutterBinding binding) async {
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

        await shoot(tester, binding, '01_login');

        // Give the Turnstile widget time to resolve before submitting.
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle(const Duration(seconds: 2));

        final invoked = await invokeButton(tester, 'Log in');
        if (invoked) {
          await tester.pumpAndSettle(const Duration(seconds: 6));
          dumpVisibleText(tester, 'right after first login invoke');
          dumpLoginControllerState('right after first login invoke');
          await tester.pumpAndSettle(const Duration(seconds: 20));
          dumpLoginControllerState('20s after first login invoke');
        } else {
          // ignore: avoid_print
          print('DEBUG: Log in button not found or disabled');
        }

        // If still on the login screen (button disabled / login failed),
        // try once more -- worth the extra few seconds given everything
        // after this depends on it.
        if (tester.any(find.text('Log in'))) {
          dumpVisibleText(tester, 'still on login, retrying invoke');
          await invokeButton(tester, 'Log in');
          await tester.pumpAndSettle(const Duration(seconds: 20));
          dumpLoginControllerState('after retry invoke');
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Login step failed: $e');
    }

    dumpVisibleText(tester, 'before 02_home shot');
    await shoot(tester, binding, '02_home');

    try {
      final sendButton = find.text('Send payment proof');
      if (tester.any(sendButton)) {
        await tapWhenReady(tester, sendButton);
        await shoot(tester, binding, '03_send_money');

        final closeIcon = find.byIcon(Icons.close);
        if (tester.any(closeIcon)) {
          await tapWhenReady(tester, closeIcon);
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Send money step failed: $e');
    }

    try {
      final activityTab = find.text('Activity');
      if (tester.any(activityTab)) {
        await tapWhenReady(tester, activityTab);

        final completedToggle = find.text('Completed');
        if (tester.any(completedToggle)) {
          await tapWhenReady(tester, completedToggle);
        }
        await shoot(tester, binding, '04_activity');
      }
    } catch (e) {
      // ignore: avoid_print
      print('Activity step failed: $e');
    }

    try {
      final profileTab = find.text('Profile');
      if (tester.any(profileTab)) {
        await tapWhenReady(tester, profileTab);
        await shoot(tester, binding, '05_profile');
      }
    } catch (e) {
      // ignore: avoid_print
      print('Profile step failed: $e');
    }

    try {
      final homeTab = find.text('Home');
      if (tester.any(homeTab)) {
        await tapWhenReady(tester, homeTab);
      }

      final menuIcon = find.byIcon(Icons.menu);
      if (tester.any(menuIcon)) {
        await tapWhenReady(tester, menuIcon);

        final guideTile = find.text('How BilSend works');
        if (tester.any(guideTile)) {
          await tapWhenReady(tester, guideTile);
          await shoot(tester, binding, '06_guide');
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Guide step failed: $e');
    }
}
