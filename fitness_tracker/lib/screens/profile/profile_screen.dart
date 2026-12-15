import 'package:flutter/material.dart';

import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';

/// Shows the signed-in user's account and body data, lets them edit it,
/// request a password-reset email, and log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.db});

  final FirestoreService db;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Stream<UserProfile?> _stream = widget.db.watchProfile();

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to see your data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // Close every screen above the AuthGate, then sign out.
    // The AuthGate then shows the login screen.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await AuthService.instance.logout();
  }

  Future<void> _sendReset(String email) async {
    try {
      await AuthService.instance.sendPasswordReset(email);
      if (mounted) showMessage(context, 'Password reset email sent to $email');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  void _edit(UserProfile profile) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _EditProfileScreen(db: widget.db, profile: profile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authUser = AuthService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: StreamBuilder<UserProfile?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(message: friendlyError(snap.error!));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          // If the profile document is missing, build one from the Auth account.
          final profile =
              snap.data ??
              UserProfile(
                uid: widget.db.uid,
                name: authUser?.displayName ?? '',
                email: authUser?.email ?? '',
              );
          final bmi = profile.bmi;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 44,
                  child: Text(
                    profile.name.isEmpty
                        ? '?'
                        : profile.name.characters.first.toUpperCase(),
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                profile.name.isEmpty ? 'No name' : profile.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              Text(
                profile.email,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              if (profile.createdAt != null)
                Text(
                  'Member since ${formatDate(profile.createdAt!)}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 20),
              Card(
                child: Column(
                  children: [
                    _InfoTile(
                      icon: Icons.cake_outlined,
                      label: 'Age',
                      value: profile.age?.toString(),
                    ),
                    _InfoTile(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Weight',
                      value: profile.weightKg == null
                          ? null
                          : '${formatNumber(profile.weightKg!)} kg',
                    ),
                    _InfoTile(
                      icon: Icons.height,
                      label: 'Height',
                      value: profile.heightCm == null
                          ? null
                          : '${formatNumber(profile.heightCm!)} cm',
                    ),
                    _InfoTile(
                      icon: Icons.favorite_border,
                      label: 'BMI',
                      value: bmi?.toStringAsFixed(1),
                    ),
                    _InfoTile(
                      icon: Icons.flag_outlined,
                      label: 'Goal',
                      value: profile.goal.isEmpty ? null : profile.goal,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _edit(profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _sendReset(profile.email),
                icon: const Icon(Icons.lock_reset),
                label: const Text('Send password reset email'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Text(
        value ?? 'Not set',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

/// Form to update the profile document (Update).
class _EditProfileScreen extends StatefulWidget {
  const _EditProfileScreen({required this.db, required this.profile});

  final FirestoreService db;
  final UserProfile profile;

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _age = TextEditingController(
    text: widget.profile.age?.toString() ?? '',
  );
  late final _weight = TextEditingController(
    text: widget.profile.weightKg == null
        ? ''
        : formatNumber(widget.profile.weightKg!),
  );
  late final _height = TextEditingController(
    text: widget.profile.heightCm == null
        ? ''
        : formatNumber(widget.profile.heightCm!),
  );
  late final _goal = TextEditingController(text: widget.profile.goal);
  bool _saving = false;

  /// Everything the user can change, as one string, to detect edits.
  String _snapshot() => [
    _name,
    _age,
    _weight,
    _height,
    _goal,
  ].map((c) => c.text.trim()).join(';');

  /// The form as it was when the screen opened.
  late final String _initialSnapshot;

  @override
  void initState() {
    super.initState();
    _initialSnapshot = _snapshot();
  }

  @override
  void dispose() {
    for (final c in [_name, _age, _weight, _height, _goal]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final updated = UserProfile(
      uid: widget.profile.uid,
      name: _name.text.trim(),
      email: widget.profile.email,
      age: int.tryParse(_age.text.trim()),
      weightKg: double.tryParse(_weight.text.trim()),
      heightCm: double.tryParse(_height.text.trim()),
      goal: _goal.text.trim(),
    );
    try {
      await widget.db.updateProfile(updated);
      await AuthService.instance.currentUser?.updateDisplayName(updated.name);
      if (!mounted) return;
      showMessage(context, 'Profile updated');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      hasChanges: () => _snapshot() != _initialSnapshot,
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name *'),
                validator: Validators.name,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _age,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return Validators.positiveInt(
                    v,
                    field: 'Age',
                    min: 10,
                    max: 100,
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Weight (kg)'),
                validator: (v) => Validators.optionalNumber(
                  v,
                  field: 'Weight',
                  min: 20,
                  max: 300,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _height,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Height (cm)'),
                validator: (v) => Validators.optionalNumber(
                  v,
                  field: 'Height',
                  min: 100,
                  max: 250,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _goal,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Fitness goal',
                  hintText: 'e.g. Lose 5 kg, run 5 km',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Save changes',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
