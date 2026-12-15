import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';

/// Edit the signed-in user's name and department.
///
/// Data flow: form -> `AuthService.updateProfile` -> `users/{uid}` in
/// Firestore -> the profile stream updates `AuthService.currentUser`, so
/// Profile, event organizer names and attendee lists show the new values.
/// Owner: Burak Ala
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _department;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final me = context.read<AuthService>().currentUser;
    _name = TextEditingController(text: me?.fullName ?? '');
    _department = TextEditingController(text: me?.department ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _department.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final error = await context.read<AuthService>().updateProfile(
      fullName: _name.text,
      department: _department.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthService>().currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _name,
                label: 'Full name',
                icon: Icons.person_outline,
                textInputAction: TextInputAction.next,
                validator: Validators.fullName,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _department,
                label: 'Department',
                icon: Icons.school_outlined,
                textInputAction: TextInputAction.done,
                validator: Validators.department,
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 12),
              Text(
                'Email: $email (cannot be changed)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
