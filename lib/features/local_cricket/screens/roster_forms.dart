import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/local_team.dart';
import '../providers/local_team_provider.dart';

const rosterInputDecoration = InputDecoration(border: OutlineInputBorder());

String _errorMessage(Object error) => error is RosterException
  ? error.message : 'Could not save to local storage. Please try again.';

class TeamFormScreen extends ConsumerStatefulWidget {
  const TeamFormScreen({super.key, this.team});
  final LocalTeam? team;

  @override
  ConsumerState<TeamFormScreen> createState() => _TeamFormScreenState();
}

class _TeamFormScreenState extends ConsumerState<TeamFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.team?.name ?? '');
  late final _shortName = TextEditingController(text: widget.team?.shortName ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _shortName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      final repo = ref.read(localTeamRepositoryProvider);
      final team = widget.team;
      String id;
      if (team == null) {
        id = (await repo.createTeam(_name.text, _shortName.text)).id;
      } else {
        await repo.updateTeam(team.id, _name.text, _shortName.text);
        id = team.id;
      }
      if (mounted) Navigator.pop(context, id);
    } catch (error) {
      if (mounted) setState(() { _saving = false; _error = _errorMessage(error); });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.team == null ? 'Create team' : 'Edit team')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Form(key: _form, child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _name, enabled: !_saving, textCapitalization: TextCapitalization.words,
            decoration: rosterInputDecoration.copyWith(labelText: 'Team name', hintText: 'e.g. Kangra Kings'),
            textInputAction: TextInputAction.next,
            validator: (v) => validateRosterName(v, 'team name'),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _shortName, enabled: !_saving, textCapitalization: TextCapitalization.characters,
            decoration: rosterInputDecoration.copyWith(labelText: 'Short name', hintText: 'e.g. KGK',
              helperText: '2–6 letters or numbers'),
            validator: validateShortName,
          ),
          const SizedBox(height: 24),
          if (_error != null) ...[
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving ? const SizedBox.square(dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
            label: Text(_saving ? 'Saving…' : 'Save team'),
          ),
        ],
      )),
    ))),
  );
}

class PlayerFormScreen extends ConsumerStatefulWidget {
  const PlayerFormScreen({super.key, required this.team, this.player});
  final LocalTeam team;
  final LocalPlayer? player;

  @override
  ConsumerState<PlayerFormScreen> createState() => _PlayerFormScreenState();
}

class _PlayerFormScreenState extends ConsumerState<PlayerFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.player?.name ?? '');
  late final _jersey = TextEditingController(text: widget.player?.jersey?.toString() ?? '');
  late PlayerRole _role = widget.player?.role ?? PlayerRole.batter;
  late BattingStyle _batting = widget.player?.battingStyle ?? BattingStyle.unspecified;
  late BowlingStyle _bowling = widget.player?.bowlingStyle ?? BowlingStyle.unspecified;
  late bool _captain = widget.player?.isCaptain ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _jersey.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(localTeamRepositoryProvider).savePlayer(
        widget.team.id, playerId: widget.player?.id, name: _name.text,
        role: _role, jersey: int.tryParse(_jersey.text.trim()),
        battingStyle: _batting, bowlingStyle: _bowling, isCaptain: _captain,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() { _saving = false; _error = _errorMessage(error); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final oldCaptain = widget.team.players.where((p) => p.isCaptain && p.id != widget.player?.id).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(widget.player == null ? 'Add player' : 'Edit player')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(key: _form, child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(widget.team.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(controller: _name, enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: rosterInputDecoration.copyWith(labelText: 'Player name'),
              validator: (v) => validateRosterName(v, 'player name')),
            const SizedBox(height: 16),
            DropdownButtonFormField<PlayerRole>(
              initialValue: _role,
              isExpanded: true,
              decoration: rosterInputDecoration.copyWith(labelText: 'Primary role'),
              items: PlayerRole.values.map((role) =>
                DropdownMenuItem(value: role, child: Text(role.label))).toList(),
              onChanged: _saving ? null : (v) { if (v != null) setState(() => _role = v); },
            ),
            const SizedBox(height: 16),
            TextFormField(controller: _jersey, enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: rosterInputDecoration.copyWith(labelText: 'Jersey number (optional)'),
              validator: validateJersey),
            const SizedBox(height: 16),
            DropdownButtonFormField<BattingStyle>(
              initialValue: _batting, isExpanded: true,
              decoration: rosterInputDecoration.copyWith(labelText: 'Batting style (optional)'),
              items: BattingStyle.values.map((style) =>
                DropdownMenuItem(value: style, child: Text(style.label))).toList(),
              onChanged: _saving ? null : (v) { if (v != null) setState(() => _batting = v); },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<BowlingStyle>(
              initialValue: _bowling, isExpanded: true,
              decoration: rosterInputDecoration.copyWith(labelText: 'Bowling style (optional)'),
              items: BowlingStyle.values.map((style) =>
                DropdownMenuItem(value: style, child: Text(style.label))).toList(),
              onChanged: _saving ? null : (v) { if (v != null) setState(() => _bowling = v); },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Team captain'),
              subtitle: _captain && oldCaptain != null
                ? Text('Replaces ${oldCaptain.name} as captain') : null,
              value: _captain, onChanged: _saving ? null : (v) => setState(() => _captain = v),
            ),
            if (_error != null) ...[
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox.square(dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
              label: Text(_saving ? 'Saving…' : 'Save player'),
            ),
          ],
        )),
      ))),
    );
  }
}
