import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/event_service.dart';

/// Wraps any part of a screen that shows events:
/// - spinner while the first data is loading,
/// - error message + Retry if loading failed,
/// - otherwise [child] (which handles its own "no events" message).
class EventsLoadState extends StatelessWidget {
  final Widget child;

  const EventsLoadState({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final events = context.watch<EventService>();

    if (events.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = events.loadError;
    if (error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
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
                onPressed: events.retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return child;
  }
}
