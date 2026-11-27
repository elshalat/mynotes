import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynotes/views/settings_view.dart';

void main() {
  testWidgets('shows account email and lets the user choose a theme', (
    tester,
  ) async {
    ThemeMode? selectedTheme;
    var switchAccountTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsView(
          email: 'person@example.com',
          onThemeModeChanged: (themeMode) => selectedTheme = themeMode,
          onSwitchAccount: () => switchAccountTapped = true,
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Account details'), findsOneWidget);
    expect(find.text('person@example.com'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    expect(selectedTheme, ThemeMode.dark);

    await tester.tap(find.text('Switch account'));
    expect(switchAccountTapped, isTrue);
  });
}
