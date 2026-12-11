import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumeet/data/mock_data.dart';
import 'package:sumeet/main.dart';
import 'package:sumeet/services/saved_events_repository.dart';
import 'package:sumeet/services/saved_events_service.dart';

void main() {
  group('SavedEventsService', () {
    late SavedEventsService saved;

    setUp(() {
      saved = SavedEventsService(repository: InMemorySavedEventsRepository());
    });
    tearDown(() => saved.dispose());

    test('logged out: nothing saved, toggle asks to log in', () async {
      expect(saved.isLoading, isFalse);
      expect(saved.savedIds, isEmpty);
      expect(await saved.toggle('e1'), 'Log in to save events');
    });

    test('save and unsave for the logged-in user', () async {
      saved.setUser('u1');
      expect(saved.isLoading, isTrue);
      await pumpEventQueue();
      expect(saved.isLoading, isFalse);

      expect(await saved.toggle('e1'), isNull);
      await pumpEventQueue();
      expect(saved.isSaved('e1'), isTrue);

      expect(await saved.toggle('e1'), isNull);
      await pumpEventQueue();
      expect(saved.isSaved('e1'), isFalse);
    });

    test('each user only sees their own saved events', () async {
      saved.setUser('u1');
      await pumpEventQueue();
      await saved.toggle('e1');
      await pumpEventQueue();

      saved.setUser('u2');
      await pumpEventQueue();
      expect(saved.isSaved('e1'), isFalse);

      saved.setUser('u1');
      await pumpEventQueue();
      expect(saved.isSaved('e1'), isTrue);
    });

    test('cancelled or past events are left out of the list', () async {
      saved.setUser('u1');
      await pumpEventQueue();
      await saved.toggle('e1');
      await saved.toggle('gone'); // an event that no longer exists
      await pumpEventQueue();
      final upcoming = MockData.events();
      expect(saved.savedEvents(upcoming).map((e) => e.id), ['e1']);
    });
  });

  testWidgets('bookmark on Event Detail shows up in My Events > Saved', (
    tester,
  ) async {
    await tester.pumpWidget(const SuMeetApp());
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

    await tester.tap(find.text('Basketball 3v3').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save event'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    expect(find.text('Saved to My Events'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('My Events'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    final remove = find.widgetWithText(OutlinedButton, 'Remove');
    expect(remove, findsOneWidget);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(remove, findsNothing);
    expect(find.textContaining('No saved events yet'), findsOneWidget);
  });
}
