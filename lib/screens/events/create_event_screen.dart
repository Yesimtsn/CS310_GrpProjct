import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/event_form.dart';

/// Create Event. Owner: Yeşim Tosun
///
/// Data flow: form -> EventService.createEvent -> Firestore `events`
/// collection. Home and My Events update by themselves from the live stream.
class CreateEventScreen extends StatelessWidget {
  const CreateEventScreen({super.key});

  Future<void> _create(BuildContext context, EventFormData data) async {
    final me = context.read<AuthService>().currentUser;
    if (me == null) return; // not logged in; can't happen after Login

    final error = await context.read<EventService>().createEvent(
      organizerId: me.id,
      title: data.title,
      category: data.category,
      dateTime: data.dateTime,
      location: data.location,
      maxParticipants: data.maxParticipants,
      description: data.description,
    );
    if (!context.mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return; // stay on the form so nothing typed is lost
    }

    // Not awaited: the form's spinner stops now, while the dialog shows.
    unawaited(_confirmAndClose(context, data.title));
  }

  Future<void> _confirmAndClose(BuildContext context, String title) async {
    await showConfirmationDialog(
      context: context,
      title: 'Event created',
      message: '$title is now visible to everyone.',
    );
    if (!context.mounted) return;
    Navigator.pop(context); // back to Home
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create event')),
      body: SafeArea(
        child: EventForm(
          submitLabel: 'Create event',
          onSubmit: (data) => _create(context, data),
        ),
      ),
    );
  }
}
