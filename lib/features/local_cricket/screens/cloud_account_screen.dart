import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/cric_ui.dart';
import '../data/firestore_team_repository.dart';
import '../providers/firebase_roster_provider.dart';
import '../providers/local_team_provider.dart';
import 'local_cricket_screen.dart';
import 'roster_forms.dart';

void openLocalCricket(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (routeContext) =>
    Consumer(builder: (_, ref, _) {
      if (ref.watch(firebaseConfigurationAvailableProvider)) return const CloudAccountScreen();
      return LocalCricketScreen(onCloudAccount: () => Navigator.of(routeContext).push(
        MaterialPageRoute<void>(builder: (_) => const CloudAccountScreen())));
    })));
}

void _openDeviceTeams(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => const LocalCricketScreen()));

class CloudAccountScreen extends ConsumerWidget {
  const CloudAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Local cricket account')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (!ref.watch(firebaseConfigurationAvailableProvider))
            const EmptyPanel(icon: Icons.cloud_off_outlined, title: 'Connect Firebase',
              message: 'The cloud database is not configured yet. Run FlutterFire configure and enable Email/Password authentication and Firestore. Your device teams are still available.')
          else
            ref.watch(firebaseRosterUserProvider).when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24),
                child: CircularProgressIndicator())),
              error: (_, _) => EmptyPanel(icon: Icons.cloud_off_outlined,
                title: 'Could not connect to Firebase',
                message: 'Check the Firebase project configuration and internet connection.',
                action: 'Retry', onAction: () {
                  ref.invalidate(firebaseRosterAppProvider);
                  ref.invalidate(firebaseRosterUserProvider);
                }),
              data: (user) => user == null
                ? const _EmailAccountForm()
                : _AccountPanel(key: ValueKey(user.uid), user: user),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _openDeviceTeams(context),
            icon: const Icon(Icons.smartphone_outlined),
            label: const Text('Teams on this device')),
          const Padding(padding: EdgeInsets.only(top: 10), child: Text(
            'Device teams are separate from cloud teams. They can be copied to your account after sign-in.',
            textAlign: TextAlign.center)),
        ]),
      ))),
    );
  }
}

class _EmailAccountForm extends ConsumerStatefulWidget {
  const _EmailAccountForm();

  @override
  ConsumerState<_EmailAccountForm> createState() => _EmailAccountFormState();
}

class _EmailAccountFormState extends ConsumerState<_EmailAccountForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hide = true;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      return 'Enter a valid email address';
    }
    return null;
  }

  Future<void> _submit({bool reset = false}) async {
    if (_busy) return;
    if (reset) {
      if (_validateEmail(_email.text) != null) {
        setState(() => _notice = 'Enter your email address first.');
        return;
      }
    } else if (!_form.currentState!.validate()) {
      return;
    }
    setState(() { _busy = true; _notice = null; });
    try {
      final auth = ref.read(firebaseRosterAuthProvider);
      if (reset) {
        await auth.sendPasswordResetEmail(email: _email.text.trim());
        if (mounted) setState(() => _notice = 'If an account exists, a password reset email has been sent.');
      } else if (_register) {
        await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
      } else {
        await auth.signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _notice = switch (error.code) {
        'network-request-failed' => 'Check your internet connection and try again.',
        'operation-not-allowed' => 'Enable Email/Password in the Firebase Authentication console.',
        'weak-password' => 'Use a stronger password.',
        'email-already-in-use' => 'Could not create account. Try signing in or resetting your password.',
        'user-not-found' when reset => 'If an account exists, a password reset email has been sent.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        _ => 'Could not complete sign-in. Check your details and try again.',
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'Firebase is unavailable. Please retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContentPanel(child: Form(key: _form, child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Icon(Icons.cloud_outlined, size: 42, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 12),
      Text(_register ? 'Create your cricket account' : 'Sign in to cloud teams',
        style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      const Text('Manage your squads across devices.', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      TextFormField(controller: _email, enabled: !_busy, keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next,
        decoration: rosterInputDecoration.copyWith(labelText: 'Email'), validator: _validateEmail),
      const SizedBox(height: 14),
      TextFormField(controller: _password, enabled: !_busy, obscureText: _hide,
        autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
        decoration: rosterInputDecoration.copyWith(labelText: 'Password',
          suffixIcon: IconButton(tooltip: _hide ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _hide = !_hide),
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
        validator: (value) => (value ?? '').length < 6 ? 'Enter at least 6 characters' : null),
      const SizedBox(height: 14),
      if (_notice != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_notice!)),
      FilledButton(onPressed: _busy ? null : () => _submit(),
        child: Text(_busy ? 'Please wait…' : _register ? 'Create account' : 'Sign in')),
      if (!_register) TextButton(onPressed: _busy ? null : () => _submit(reset: true),
        child: const Text('Forgot password?')),
      TextButton(onPressed: _busy ? null : () => setState(() {
        _register = !_register; _notice = null; _password.clear();
      }), child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create account')),
    ],
  )));
}

class _AccountPanel extends ConsumerStatefulWidget {
  const _AccountPanel({super.key, required this.user});
  final User user;

  @override
  ConsumerState<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends ConsumerState<_AccountPanel> {
  bool _busy = false;
  String? _notice;

  Future<void> _copyDeviceTeams() async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Copy device teams to cloud?'),
      content: Text('Copy your teams and player details to ${widget.user.email ?? 'this account'}. '
        'Existing cloud teams will not be overwritten. Device copies will remain.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Copy teams')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    setState(() { _busy = true; _notice = null; });
    var imported = 0;
    var existing = 0;
    final skipped = <String>[];
    try {
      final cloud = ref.read(rosterRepositoryProvider(widget.user.uid)) as FirestoreTeamRepository;
      final teams = await ref.read(localTeamRepositoryProvider).watchTeams().first
        .timeout(const Duration(seconds: 15));
      for (final team in teams) {
        if (!mounted || ref.read(firebaseRosterUserProvider).valueOrNull?.uid != widget.user.uid) break;
        final result = await cloud.importTeam(team);
        switch (result) {
          case TeamImportResult.imported: imported++;
          case TeamImportResult.alreadyExists: existing++;
          case TeamImportResult.nameConflict: skipped.add('${team.name} (name already used)');
          case TeamImportResult.tooLarge: skipped.add('${team.name} (over 100 players)');
        }
      }
      if (mounted) setState(() => _notice = teams.isEmpty
        ? 'No teams on this device yet.'
        : 'Copied $imported, already copied $existing, skipped ${skipped.length}.'
          '${skipped.isEmpty ? '' : '\n${skipped.join(', ')}'}');
    } catch (_) {
      if (mounted) setState(() => _notice =
        'Copy stopped after $imported new teams. Your device data is safe. Retry to copy the rest.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() { _busy = true; _notice = null; });
    try {
      await ref.read(firebaseRosterAuthProvider).signOut();
    } catch (_) {
      if (mounted) setState(() => _notice = 'Could not sign out. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContentPanel(child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Icon(Icons.cloud_done_outlined, size: 42),
      const SizedBox(height: 12),
      Text(widget.user.email ?? 'Signed in', textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      const Text('Your cloud teams are private to this account.', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: _busy ? null : () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => LocalCricketScreen(ownerUid: widget.user.uid))),
        icon: const Icon(Icons.groups_outlined), label: const Text('Open cloud teams')),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: _busy ? null : _copyDeviceTeams,
        icon: const Icon(Icons.cloud_upload_outlined), label: const Text('Copy device teams to cloud')),
      if (_busy) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator()),
      if (_notice != null) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(_notice!)),
      TextButton.icon(onPressed: _busy ? null : _signOut,
        icon: const Icon(Icons.logout), label: const Text('Sign out')),
    ],
  ));
}
