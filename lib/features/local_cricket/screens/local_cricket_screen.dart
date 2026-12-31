import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../widgets/cric_ui.dart';
import '../models/local_team.dart';
import '../providers/local_team_provider.dart';
import 'roster_forms.dart';
import '../providers/firebase_roster_provider.dart';

class LocalCricketScreen extends ConsumerStatefulWidget {
  const LocalCricketScreen({super.key, this.ownerUid, this.onCloudAccount});
  final String? ownerUid;
  final VoidCallback? onCloudAccount;

  @override
  ConsumerState<LocalCricketScreen> createState() => _LocalCricketScreenState();
}

class _LocalCricketScreenState extends ConsumerState<LocalCricketScreen> {
  String _search = '';

  void _openTeam(String id) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LocalTeamScreen(teamId: id, ownerUid: widget.ownerUid)));
  }

  Future<void> _createTeam() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => TeamFormScreen(ownerUid: widget.ownerUid)),
    );
    if (mounted && id != null) _openTeam(id);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ownerUid != null && ref.watch(firebaseRosterUserProvider).valueOrNull?.uid != widget.ownerUid) {
      return const CloudSessionExpiredScreen();
    }
    final teamsProvider = rosterTeamsProvider(widget.ownerUid);
    final teams = ref.watch(teamsProvider);
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.ownerUid == null ? 'Local cricket' : 'Cloud teams'),
        actions: [if (widget.onCloudAccount != null) IconButton(
          icon: const Icon(Icons.cloud_outlined), tooltip: 'Cloud account', onPressed: widget.onCloudAccount)]),
      body: SafeArea(child: teams.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _StorageError(cloud: widget.ownerUid != null, onRetry: () => ref.invalidate(teamsProvider)),
        data: (allTeams) {
          final query = _search.trim().toLowerCase();
          final visible = allTeams.where((t) => t.name.toLowerCase().contains(query) ||
            t.shortName.toLowerCase().contains(query)).toList();
          final playerCount = allTeams.fold<int>(0, (total, team) => total + team.players.length);
          return Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 36), children: [
              ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(backgroundColor: colors.surfaceLight,
                    child: Icon(Icons.sports_cricket, color: colors.primary)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(widget.ownerUid == null ? 'Your local teams' : 'Your cloud teams', style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 22))),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _Metric(count: allTeams.length, label: 'Teams')),
                  const SizedBox(width: 12),
                  Expanded(child: _Metric(count: playerCount, label: 'Players')),
                ]),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: FilledButton.icon(
                  onPressed: _createTeam, icon: const Icon(Icons.add), label: const Text('Create team'))),
              ])),
              const SizedBox(height: 18),
              if (allTeams.isNotEmpty) ...[
                TextField(
                  onChanged: (value) => setState(() => _search = value),
                  decoration: rosterInputDecoration.copyWith(
                    prefixIcon: const Icon(Icons.search), hintText: 'Search local teams'),
                ),
                SectionTitle('${visible.length} ${visible.length == 1 ? 'team' : 'teams'}'),
              ],
              if (allTeams.isEmpty)
                const EmptyPanel(icon: Icons.groups_outlined, title: 'Build your first team',
                  message: 'Create a team, then add its players and select their roles.')
              else if (visible.isEmpty)
                const EmptyPanel(icon: Icons.search_off, title: 'No matching teams',
                  message: 'Try a different team name or abbreviation.')
              else
                ...visible.map((team) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RosterTile(
                    onTap: () => _openTeam(team.id),
                    avatar: _TeamAvatar(team.shortName),
                    title: team.name,
                    subtitle: '${team.players.length} ${team.players.length == 1 ? 'player' : 'players'}',
                    trailing: const Icon(Icons.chevron_right),
                  ),
                )),
              const SizedBox(height: 12),
              Row(children: [
                Icon(widget.ownerUid == null ? Icons.storage_outlined : Icons.cloud_done_outlined, size: 16, color: colors.textMuted),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.ownerUid == null ? 'Teams are saved on this device.' : 'Teams sync to your Firebase account. Editing requires an internet connection.',
                  style: TextStyle(color: colors.textMuted, fontSize: 12))),
              ]),
            ]),
          ));
        },
      )),
    );
  }
}

class LocalTeamScreen extends ConsumerStatefulWidget {
  const LocalTeamScreen({super.key, required this.teamId, this.ownerUid});
  final String teamId;
  final String? ownerUid;

  @override
  ConsumerState<LocalTeamScreen> createState() => _LocalTeamScreenState();
}

class _LocalTeamScreenState extends ConsumerState<LocalTeamScreen> {
  PlayerRole? _filter;
  bool _mutating = false;

  Future<void> _editTeam(LocalTeam team) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => TeamFormScreen(team: team, ownerUid: widget.ownerUid)),
    );
  }

  Future<void> _editPlayer(LocalTeam team, [LocalPlayer? player]) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PlayerFormScreen(team: team, player: player, ownerUid: widget.ownerUid)),
    );
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(title), content: Text(message), actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
      ],
    )) ?? false;
  }

  Future<void> _deleteTeam(LocalTeam team) async {
    if (_mutating) return;
    if (!await _confirm('Delete ${team.name}?', widget.ownerUid == null ? 'This removes the team and all its players from this device.' : 'This removes the team and all its players from your cloud account.')) return;
    if (!mounted) return;
    setState(() => _mutating = true);
    try {
      await ref.read(rosterRepositoryProvider(widget.ownerUid)).deleteTeam(team.id);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _mutating = false);
        _showError(error);
      }
    }
  }

  Future<void> _deletePlayer(LocalTeam team, LocalPlayer player) async {
    if (_mutating) return;
    if (!await _confirm('Remove ${player.name}?', 'This player will be removed from ${team.name}.')) return;
    if (!mounted) return;
    setState(() => _mutating = true);
    try {
      await ref.read(rosterRepositoryProvider(widget.ownerUid)).deletePlayer(team.id, player.id);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  void _showError(Object error) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(error is RosterException ? error.message : 'Could not update the team. Check your connection and try again.')),
  );

  void _playerActions(LocalTeam team, LocalPlayer player) async {
    final action = await showModalBottomSheet<String>(
      context: context, showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(player.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(player.role.label)),
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit player'),
            onTap: () => Navigator.pop(sheetContext, 'edit')),
          ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Remove player'),
            onTap: () => Navigator.pop(sheetContext, 'delete')),
          const SizedBox(height: 8),
        ],
      )),
    );
    if (!mounted) return;
    if (action == 'edit') await _editPlayer(team, player);
    if (action == 'delete') await _deletePlayer(team, player);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ownerUid != null && ref.watch(firebaseRosterUserProvider).valueOrNull?.uid != widget.ownerUid) {
      return const CloudSessionExpiredScreen();
    }
    final teamsProvider = rosterTeamsProvider(widget.ownerUid);
    final state = ref.watch(teamsProvider);
    final team = state.valueOrNull?.where((team) => team.id == widget.teamId).firstOrNull;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team profile'),
        actions: [
          if (team != null) PopupMenuButton<String>(
            tooltip: 'Team actions',
            enabled: !_mutating,
            onSelected: (action) {
              if (action == 'edit') _editTeam(team);
              if (action == 'delete') _deleteTeam(team);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit team')),
              PopupMenuItem(value: 'delete', child: Text('Delete team')),
            ],
          ),
        ],
      ),
      body: SafeArea(child: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _StorageError(cloud: widget.ownerUid != null, onRetry: () => ref.invalidate(teamsProvider)),
        data: (teams) {
          if (team == null) {
            return Center(child: Text(_mutating ? 'Removing team…' : 'Team not found'));
          }
          final visible = team.players.where((p) => _filter == null || p.role == _filter).toList();
          return Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
              ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  _TeamAvatar(team.shortName, large: true),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(team.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
                    Text('${team.players.length} squad ${team.players.length == 1 ? 'member' : 'members'}', style: TextStyle(color: colors.textMuted)),
                  ])),
                ]),
                const SizedBox(height: 16),
                for (var i = 0; i < PlayerRole.values.length; i += 2) ...[
                  Row(children: [
                    Expanded(child: _Metric(count: team.count(PlayerRole.values[i]),
                      label: PlayerRole.values[i].plural)),
                    const SizedBox(width: 8),
                    Expanded(child: _Metric(count: team.count(PlayerRole.values[i + 1]),
                      label: PlayerRole.values[i + 1].plural)),
                  ]),
                  if (i == 0) const SizedBox(height: 8),
                ],
              ])),
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: _mutating ? null : () => _editPlayer(team),
                icon: const Icon(Icons.person_add_alt_1), label: const Text('Add player'))),
              const SectionTitle('Squad'),
              if (team.players.isNotEmpty) ...[
                Wrap(spacing: 6, runSpacing: 6, children: [
                  ChoiceChip(label: const Text('All'), selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null)),
                  ...PlayerRole.values.map((role) => ChoiceChip(
                    label: Text(role.plural), selected: _filter == role,
                    onSelected: (_) => setState(() => _filter = role))),
                ]),
                const SizedBox(height: 12),
              ],
              if (team.players.isEmpty)
                const EmptyPanel(icon: Icons.person_add_alt_1, title: 'No players yet',
                  message: 'Add the players who will represent this team.')
              else if (visible.isEmpty)
                const EmptyPanel(icon: Icons.filter_list_off, title: 'No players in this role',
                  message: 'Select All to view the full squad.')
              else
                ...visible.map((player) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _RosterTile(
                    onTap: _mutating ? null : () => _playerActions(team, player),
                    avatar: CircleAvatar(backgroundColor: colors.surfaceLight,
                      foregroundColor: colors.primary,
                      child: player.jersey == null ? const Icon(Icons.person_outline) : Text('${player.jersey}')),
                    title: player.name,
                    subtitle: [player.role.label, if (player.isCaptain) 'Captain',
                      if (player.battingStyle != BattingStyle.unspecified) player.battingStyle.label,
                      if (player.bowlingStyle != BowlingStyle.unspecified) player.bowlingStyle.label].join(' · '),
                    trailing: IconButton(tooltip: 'Player actions: ${player.name}',
                      onPressed: _mutating ? null : () => _playerActions(team, player),
                      icon: const Icon(Icons.more_vert)),
                  ),
                )),
            ]),
          ));
        },
      )),
    );
  }
}

class _TeamAvatar extends StatelessWidget {
  const _TeamAvatar(this.code, {this.large = false});
  final String code;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final size = large ? 66.0 : 48.0;
    return Container(width: size, height: size,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: colors.surfaceLight, borderRadius: BorderRadius.circular(14)),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(code, style: TextStyle(
        color: colors.primary, fontWeight: FontWeight.w800, fontSize: large ? 18 : 14))),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.count, required this.label});
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.surfaceLight, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$count', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 23, color: colors.primary)),
        Text(label, style: TextStyle(color: colors.textSecondary, fontSize: 12)),
      ]),
    );
  }
}

class _RosterTile extends StatelessWidget {
  const _RosterTile({required this.onTap, required this.avatar, required this.title,
    required this.subtitle, required this.trailing});
  final VoidCallback? onTap;
  final Widget avatar;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(onTap: onTap, leading: avatar,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: TextStyle(color: colors.textMuted)),
        trailing: trailing,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4)),
    );
  }
}

class _StorageError extends StatelessWidget {
  const _StorageError({required this.onRetry, required this.cloud});
  final bool cloud;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(18),
    child: EmptyPanel(icon: Icons.storage_outlined, title: cloud ? 'Cloud teams unavailable' : 'Local storage unavailable',
      message: cloud ? 'Check your connection, sign-in and Firestore rules, then retry.' : 'Your teams could not be loaded. Please retry.', action: 'Try again', onAction: onRetry),
  ));
}
