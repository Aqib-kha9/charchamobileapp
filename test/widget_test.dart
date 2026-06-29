// This is a basic Flutter widget test for the CHARCHA app.
//
// To perform an interaction with a widget in the test, use the WidgetTester
// utility in the flutter_test package. For example: you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:charcha_frontend/config/app_config.dart';
import 'package:charcha_frontend/screens/splash_screen.dart';

void main() {
  testWidgets('Splash screen displays app name and tagline',
      (WidgetTester tester) async {
    // Build the splash screen and trigger a frame.
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(onComplete: () {}),
      ),
    );

    // Pump a few frames to let the staggered entrance animations settle.
    await tester.pump(const Duration(seconds: 2));

    // Verify that the app name is displayed.
    expect(find.text(AppConfig.appName), findsOneWidget);

    // Verify that the tagline is displayed.
    expect(find.text(AppConfig.tagline), findsOneWidget);
  });
}
