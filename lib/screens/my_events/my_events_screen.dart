import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../routes.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../services/saved_events_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/category_style.dart';
import '../../utils/date_format.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/event_card.dart';
import '../../widgets/events_load_state.dart';

/// My Events screen: Joined, Created and Saved tabs, each event a card with
/// a Leave / Cancel event / Remove action. See CS310_Group30_Step2.1 wireframes.
/// Owner: Burak Ala (Saved tab: Yeşim Tosun)
class MyEventsScreen extends StatelessWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthService>().currentUser;
    final events = context.watch<EventService>();
    final joined = me == null ? <Event>[] : events.joinedEvents(me.id);
    final created = me == null ? <Event>[] : events.createdEvents(me.id);
    final saved = context.watch<SavedEventsService>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Events'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Joined'),
              Tab(text: 'Created'),
              Tab(text: 'Saved'),
            ],
          ),
        ),
        body: EventsLoadState(
          child: TabBarView(
            children: [
              _EventList(
                events: joined,
                emptyText: 'You have not joined any events yet.',
                actionLabel: 'Leave',
                onAction: (e) => _leave(context, e, me!.id),
              ),
              _EventList(
                events: created,
                emptyText: 'You have not created any events yet.',
                actionLabel: 'Cancel event',
                onAction: (e) => _cancel(context, e, me!.id),
              ),
              _SavedTab(
                saved: saved,
                events: saved.savedEvents(events.upcomingEvents),
                onRemove: (e) => _unsave(context, e),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Saved tab: removing a bookmark is easy to undo, so no dialog.
  Future<void> _unsave(BuildContext context, Event event) async {
    final error = await context.read<SavedEventsService>().toggle(event.id);
    if (!context.mounted) return;
    _snack(context, error ?? 'Removed from saved');
  }

  Future<void> _leave(BuildContext context, Event event, String userId) async {
    final ok = await showConfirmationDialog(
      context: context,
      title: 'Leave this event?',
      message: 'You will be removed from ${event.title}.',
      confirmLabel: 'Leave',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await context.read<EventService>().leaveEvent(
      event.id,
      userId,
    );
    if (!context.mounted) return;
    _snack(context, error ?? 'You left the event.');
  }

  Future<void> _cancel(BuildContext context, Event event, String userId) async {
    final ok = await showConfirmationDialog(
      context: context,
      title: 'Cancel this event?',
      message: '${event.title} will be removed for everyone.',
      confirmLabel: 'Cancel event',
      cancelLabel: 'Keep',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await context.read<EventService>().cancelEvent(
      event.id,
      userId,
    );
    if (!context.mounted) return;
    _snack(context, error ?? 'Event cancelled.');
  }
}

/// Saved tab: its own loading / error state (the saved list loads
/// separately from the events), then the same cards as the other tabs.
class _SavedTab extends StatelessWidget {
  final SavedEventsService saved;
  final List<Event> events;
  final void Function(Event) onRemove;

  const _SavedTab({
    required this.saved,
    required this.events,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (saved.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = saved.loadError;
    if (error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 44),
                ),
                onPressed: saved.retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    return _EventList(
      events: events,
      emptyText:
          'No saved events yet. Tap the bookmark on an event to save it.',
      actionLabel: 'Remove',
      onAction: onRemove,
    );
  }
}

class _EventList extends StatelessWidget {
  final List<Event> events;
  final String emptyText;
  final String actionLabel;
  final void Function(Event) onAction;

  const _EventList({
    required this.events,
    required this.emptyText,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, i) => _MyEventCard(
        event: events[i],
        actionLabel: actionLabel,
        onAction: () => onAction(events[i]),
      ),
    );
  }
}

/// Compact card: title, time | place, joined / capacity and one action.
class _MyEventCard extends StatelessWidget {
  final Event event;
  final String actionLabel;
  final VoidCallback onAction;

  const _MyEventCard({
    required this.event,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = event.category.styleFor(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return EventGradientBox(
      category: event.category,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.eventDetail,
        arguments: event.id,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryTag(category: event.category, onGradient: true),
          const SizedBox(height: 10),
          Text(
            event.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(height: 1.15),
          ),
          const SizedBox(height: 4),
          Text(
            '${DateFormatter.card(event.dateTime)}  ·  ${event.location}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: style.onGradientSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          // Wrap so a long label or big system font moves the button to
          // its own line instead of overflowing on narrow phones.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                event.capacityLabel,
                style: text.bodyMedium?.copyWith(
                  color: style.onGradientSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 40),
                  backgroundColor: dark
                      ? Colors.black.withValues(alpha: 0.35)
                      : Colors.white.withValues(alpha: 0.85),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1.5),
                ),
                child: Text(actionLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
