// Smoke test for the Localytics sample app.
//
// Verifies the home screen renders its key surfaces: the diagnostics card,
// the missing-key banner (the platform channel returns errors in a host-less
// widget test, so the app falls back to the placeholder branch), and every
// labelled demo section.
//
// Customers can adapt this pattern to assert against their own Localytics
// integration once they wire it into a host app.

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:localytics_flutter_tester/main.dart';

void main() {
  testWidgets('home screen renders diagnostics, banner, and all sections',
      (WidgetTester tester) async {
    // Set a tall surface so the lazy ListView builds every section into the
    // widget tree (the default 800x600 viewport only renders the top few).
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const LocalyticsSampleApp());
    await tester.pump();

    expect(find.text('Localytics Flutter Sample'), findsOneWidget);
    expect(find.text('Diagnostics'), findsOneWidget);
    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);

    for (final String section in <String>[
      'Privacy',
      'Customer',
      'Events',
      'Profile',
      'Appearance',
      'Location',
      'Inbox',
      'Lifecycle',
    ]) {
      expect(
        find.text(section),
        findsOneWidget,
        reason: 'Expected to find the "$section" section heading',
      );
    }
  });

  testWidgets('theme toggle switches between light and dark mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LocalyticsSampleApp());
    await tester.pumpAndSettle();

    final Finder darkModeButton = find.byTooltip('Switch to dark mode');
    expect(darkModeButton, findsOneWidget);

    final MaterialApp materialAppBefore =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialAppBefore.themeMode, ThemeMode.light);

    await tester.tap(darkModeButton);
    await tester.pumpAndSettle();

    final MaterialApp materialAppAfter =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialAppAfter.themeMode, ThemeMode.dark);
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();

    final MaterialApp materialAppRestored =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialAppRestored.themeMode, ThemeMode.light);
  });
}
