import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sumeet/main.dart';
import 'package:sumeet/models/event.dart';
import 'package:sumeet/services/event_service.dart';
import 'package:sumeet/services/settings_service.dart';

import 'support/test_accounts.dart';

Future<void> _login(WidgetTester tester, SharedPreferences prefs) async {
  await tester.pumpWidget(
    SuMeetApp(prefs: prefs, authRepository: testAccounts()),
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'University email'),
    'demo@sabanciuniv.edu',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password'),
    'demo123',
  );
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}

void main() {
  test('settings load saved values and fall back on bad ones', () async {
    SharedPreferences.setMockInitialValues({
      SettingsService.homeCategoryKey: EventCategory.values.first.name,
      SettingsService.homeDateKey: 'not_a_filter',
      SettingsService.darkModeKey: true,
    });
    final s = SettingsService(prefs: await SharedPreferences.getInstance());
    expect(s.homeCategory, EventCategory.values.first);
    expect(s.homeDate, DateFilter.any);
    expect(s.themeMode, ThemeMode.dark);
  });

  test('settings are written to Shared Preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs: prefs);
    await s.setHomeFilters(
      category: EventCategory.values.last,
      date: DateFilter.values.last,
    );
    await s.setDarkMode(true);
    expect(
      prefs.getString(SettingsService.homeCategoryKey),
      EventCategory.values.last.name,
    );
    expect(
      prefs.getString(SettingsService.homeDateKey),
      DateFilter.values.last.name,
    );
    expect(prefs.getBool(SettingsService.darkModeKey), true);
    await s.setHomeFilters(category: null, date: DateFilter.any);
    expect(prefs.getString(SettingsService.homeCategoryKey), isNull);
  });

  testWidgets('Profile dark mode switch changes the theme and is saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await _login(tester, prefs);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(prefs.getBool(SettingsService.darkModeKey), true);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
  });

  testWidgets('Home restores the saved category filter', (tester) async {
    final first = EventCategory.values.first;
    SharedPreferences.setMockInitialValues({
      SettingsService.homeCategoryKey: first.name,
    });
    final prefs = await SharedPreferences.getInstance();
    await _login(tester, prefs);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, first.label),
    );
    expect(chip.selected, isTrue);
  });
}
