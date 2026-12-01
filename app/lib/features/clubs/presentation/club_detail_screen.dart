import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/dependency_injection.dart';
import '../domain/club.dart';
import '../domain/club_details_repository.dart';
import 'club_details_cubit.dart';

class ClubDetailScreen extends StatelessWidget {
  const ClubDetailScreen({required this.clubId, required this.club, super.key});

  final String clubId;
  final Club? club;

  @override
  Widget build(BuildContext context) {
    if (club == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Club')),
        body: const Center(
          child: Text('Ce club n’est plus disponible dans cet annuaire.'),
        ),
      );
    }

    return BlocProvider(
      create: (_) => getClubDetailsCubit()..load(clubId),
      child: _ClubDetailView(club: club!),
    );
  }
}

class _ClubDetailView extends StatelessWidget {
  const _ClubDetailView({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(club.name),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Annonces'),
              Tab(text: 'Sondages'),
              Tab(text: 'Cotisations'),
            ],
          ),
        ),
        body: BlocBuilder<ClubDetailsCubit, ClubDetailsState>(
          builder: (context, state) {
            if (state.loading && !state.membershipLoaded) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error != null && !state.membershipLoaded) {
              return _LoadError(
                message: state.error!,
                onRetry: () => context.read<ClubDetailsCubit>().load(club.id),
              );
            }
            return Column(
              children: [
                _ClubHeader(club: club, state: state),
                if (state.canManage)
                  _ManagementActions(club: club, state: state),
                if (state.actionError != null)
                  MaterialBanner(
                    content: Text(state.actionError!),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            context.read<ClubDetailsCubit>().load(club.id),
                        child: const Text('Actualiser'),
                      ),
                    ],
                  ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _AnnouncementList(
                        items: state.announcements,
                        hidden: !state.approvedMember,
                        canDelete: state.isPresident,
                        onDelete: (announcementId) => context
                            .read<ClubDetailsCubit>()
                            .deleteAnnouncement(club.id, announcementId),
                      ),
                      _PollList(
                        polls: state.polls,
                        hidden: !state.approvedMember,
                        canVote: state.approvedMember,
                        pending: state.actionPending,
                        canDelete: state.isPresident,
                        onVote: (pollId, optionIndex) => context
                            .read<ClubDetailsCubit>()
                            .vote(club.id, pollId, optionIndex),
                        onDelete: (pollId) => context
                            .read<ClubDetailsCubit>()
                            .deletePoll(club.id, pollId),
                      ),
                      _DuesList(
                        dues: state.dues,
                        hidden: !state.approvedMember,
                        canManage: state.canManage,
                        canDelete: state.isPresident,
                        onUpdatePayment: (dueId, userId, status) => context
                            .read<ClubDetailsCubit>()
                            .updatePayment(club.id, dueId, userId, status),
                        onDelete: (dueId) => context
                            .read<ClubDetailsCubit>()
                            .deleteDue(club.id, dueId),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ClubHeader extends StatelessWidget {
  const _ClubHeader({required this.club, required this.state});

  final Club club;
  final ClubDetailsState state;

  @override
  Widget build(BuildContext context) {
    final membership = state.membership;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    club.category,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                if (membership?.approved ?? false)
                  Chip(label: Text(_roleLabel(membership!.role))),
              ],
            ),
            const SizedBox(height: 8),
            Text(club.description),
            if (state.membershipLoaded && membership == null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: state.actionPending
                    ? null
                    : () => context.read<ClubDetailsCubit>().requestMembership(
                        club.id,
                      ),
                icon: const Icon(Icons.group_add_outlined),
                label: Text(
                  state.actionPending
                      ? 'Demande en cours…'
                      : 'Demander à rejoindre',
                ),
              ),
            ] else if (membership?.status == 'pending') ...[
              const SizedBox(height: 12),
              const Chip(
                avatar: Icon(Icons.hourglass_top, size: 18),
                label: Text('Demande en attente'),
              ),
            ] else if (membership?.status == 'rejected') ...[
              const SizedBox(height: 12),
              const Chip(label: Text('Demande refusée')),
            ] else if (membership?.approved == true &&
                membership?.role != 'president') ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: state.actionPending
                    ? null
                    : () => context.read<ClubDetailsCubit>().leaveClub(club.id),
                icon: const Icon(Icons.exit_to_app),
                label: const Text('Quitter le club'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
    'president' => 'Président',
    'treasurer' => 'Trésorier',
    _ => 'Membre',
  };
}

class _ManagementActions extends StatelessWidget {
  const _ManagementActions({required this.club, required this.state});

  final Club club;
  final ClubDetailsState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: state.actionPending
              ? null
              : () => _createResource(context, club, _CreateKind.announcement),
          icon: const Icon(Icons.campaign_outlined),
          label: const Text('Nouvelle annonce'),
        ),
        OutlinedButton.icon(
          onPressed: state.actionPending
              ? null
              : () => _createResource(context, club, _CreateKind.poll),
          icon: const Icon(Icons.poll_outlined),
          label: const Text('Nouveau sondage'),
        ),
        OutlinedButton.icon(
          onPressed: state.actionPending
              ? null
              : () => _createResource(context, club, _CreateKind.due),
          icon: const Icon(Icons.payments_outlined),
          label: const Text('Nouvelle cotisation'),
        ),
        if (state.membership?.role == 'president')
          OutlinedButton.icon(
            onPressed: () => _showMembers(context, club),
            icon: const Icon(Icons.group_outlined),
            label: Text(
              'Membres (${state.approvedMemberCount})'
              '${state.pendingRequestCount == 0 ? '' : ' · ${state.pendingRequestCount} en attente'}',
            ),
          ),
      ],
    ),
  );
}

enum _CreateKind { announcement, poll, due }

Future<void> _createResource(
  BuildContext context,
  Club club,
  _CreateKind kind,
) {
  final cubit = context.read<ClubDetailsCubit>();
  return showDialog<void>(
    context: context,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _CreateResourceDialog(club: club, kind: kind),
    ),
  );
}

Future<void> _showMembers(BuildContext context, Club club) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: context.read<ClubDetailsCubit>(),
      child: _MembersSheet(club: club),
    ),
  );
}

class _CreateResourceDialog extends StatefulWidget {
  const _CreateResourceDialog({required this.club, required this.kind});

  final Club club;
  final _CreateKind kind;

  @override
  State<_CreateResourceDialog> createState() => _CreateResourceDialogState();
}

class _CreateResourceDialogState extends State<_CreateResourceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _controllers;

  List<String> get _labels => switch (widget.kind) {
    _CreateKind.announcement => ['Titre', 'Contenu'],
    _CreateKind.poll => ['Question', 'Option 1', 'Option 2'],
    _CreateKind.due => ['Libellé', 'Montant (ex. 25.50)'],
  };

  String get _title => switch (widget.kind) {
    _CreateKind.announcement => 'Publier une annonce',
    _CreateKind.poll => 'Créer un sondage',
    _CreateKind.due => 'Créer une cotisation',
  };

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _labels.length,
      (_) => TextEditingController(),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _serverFieldError(ClubDetailsState state, int index) {
    final key = switch (widget.kind) {
      _CreateKind.announcement => index == 0 ? 'title' : 'body',
      _CreateKind.poll => switch (index) {
        0 => 'question',
        1 => 'options.0',
        _ => 'options.1',
      },
      _CreateKind.due => index == 0 ? 'title' : 'amountCents',
    };
    return state.fieldErrors[key];
  }

  Future<void> _submit(ClubDetailsCubit cubit) async {
    if (!_formKey.currentState!.validate()) return;
    final values = _controllers
        .map((controller) => controller.text.trim())
        .toList();
    switch (widget.kind) {
      case _CreateKind.announcement:
        await cubit.createAnnouncement(widget.club.id, values[0], values[1]);
        return;
      case _CreateKind.poll:
        await cubit.createPoll(
          widget.club.id,
          values[0],
          values.sublist(1),
          DateTime.now().add(const Duration(days: 7)),
        );
        return;
      case _CreateKind.due:
        final parts = values[1].split('.');
        final whole = int.parse(parts[0]);
        final cents = parts.length == 1
            ? 0
            : int.parse(parts[1].padRight(2, '0'));
        await cubit.createDue(
          widget.club.id,
          values[0],
          whole * 100 + cents,
          DateTime.now().add(const Duration(days: 7)),
        );
        return;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<ClubDetailsCubit, ClubDetailsState>(
    listenWhen: (previous, current) =>
        !previous.actionSucceeded && current.actionSucceeded,
    listener: (context, _) => Navigator.pop(context),
    child: BlocBuilder<ClubDetailsCubit, ClubDetailsState>(
      builder: (context, state) => AlertDialog(
        title: Text(_title),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < _labels.length; index++) ...[
                  TextFormField(
                    controller: _controllers[index],
                    minLines:
                        widget.kind == _CreateKind.announcement && index == 1
                        ? 3
                        : 1,
                    maxLines:
                        widget.kind == _CreateKind.announcement && index == 1
                        ? 5
                        : 1,
                    keyboardType: widget.kind == _CreateKind.due && index == 1
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: _labels[index],
                      errorText: _serverFieldError(state, index),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Ce champ est requis';
                      if (widget.kind == _CreateKind.due &&
                          index == 1 &&
                          (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                              double.parse(text) <= 0)) {
                        return 'Entrez un montant supérieur à zéro';
                      }
                      return null;
                    },
                  ),
                  if (index != _labels.length - 1) const SizedBox(height: 12),
                ],
                if (state.actionError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.actionError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.actionPending
                ? null
                : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: state.actionPending
                ? null
                : () => _submit(context.read<ClubDetailsCubit>()),
            child: state.actionPending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Publier'),
          ),
        ],
      ),
    ),
  );
}

class _MembersSheet extends StatelessWidget {
  const _MembersSheet({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: BlocBuilder<ClubDetailsCubit, ClubDetailsState>(
      builder: (context, state) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (context, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Membres',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    label: const Text('Terminé'),
                  ),
                ],
              ),
            ),
            if (state.actionError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  state.actionError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: state.members.length,
                itemBuilder: (context, index) {
                  final member = state.members[index];
                  final pending = member.status == 'pending';
                  return ListTile(
                    title: Text(member.name),
                    subtitle: Text('${member.email} • ${member.status}'),
                    trailing: pending
                        ? Wrap(
                            children: [
                              IconButton(
                                tooltip: 'Accepter comme membre',
                                onPressed: state.actionPending
                                    ? null
                                    : () => context
                                          .read<ClubDetailsCubit>()
                                          .updateMembership(
                                            club.id,
                                            member.id,
                                            'approved',
                                          ),
                                icon: const Icon(Icons.check),
                              ),
                              IconButton(
                                tooltip: 'Refuser',
                                onPressed: state.actionPending
                                    ? null
                                    : () => context
                                          .read<ClubDetailsCubit>()
                                          .updateMembership(
                                            club.id,
                                            member.id,
                                            'rejected',
                                          ),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          )
                        : Wrap(
                            spacing: 4,
                            children: [
                              Chip(label: Text(member.role)),
                              if (member.role == 'treasurer')
                                IconButton(
                                  tooltip: 'Retirer le rôle de trésorier',
                                  onPressed: state.actionPending
                                      ? null
                                      : () => context
                                            .read<ClubDetailsCubit>()
                                            .updateMembership(
                                              club.id,
                                              member.id,
                                              'approved',
                                              role: 'member',
                                            ),
                                  icon: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                  ),
                                )
                              else if (member.role == 'member' &&
                                  state.treasurerCount < 2)
                                IconButton(
                                  tooltip: 'Nommer trésorier',
                                  onPressed: state.actionPending
                                      ? null
                                      : () => context
                                            .read<ClubDetailsCubit>()
                                            .updateMembership(
                                              club.id,
                                              member.id,
                                              'approved',
                                              role: 'treasurer',
                                            ),
                                  icon: const Icon(
                                    Icons.account_balance_wallet,
                                  ),
                                ),
                              if (member.role != 'president')
                                IconButton(
                                  tooltip: 'Supprimer ce membre',
                                  onPressed: state.actionPending
                                      ? null
                                      : () => context
                                            .read<ClubDetailsCubit>()
                                            .removeMember(club.id, member.id),
                                  icon: const Icon(
                                    Icons.person_remove_outlined,
                                  ),
                                ),
                            ],
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AnnouncementList extends StatelessWidget {
  const _AnnouncementList({
    required this.items,
    required this.hidden,
    required this.canDelete,
    required this.onDelete,
  });

  final List<ClubAnnouncement> items;
  final bool hidden;
  final bool canDelete;
  final void Function(String announcementId) onDelete;

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Rejoignez le club pour consulter ses annonces.'),
        ),
      );
    }
    if (items.isEmpty) {
      return const _EmptyState('Aucune annonce pour le moment.');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = items[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (canDelete)
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'Supprimer l’annonce',
                      onPressed: () => onDelete(item.id),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(item.body),
                const SizedBox(height: 8),
                Text(
                  MaterialLocalizations.of(context)
                      .formatMediumDate(item.createdAt.toLocal()),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PollList extends StatelessWidget {
  const _PollList({
    required this.polls,
    required this.hidden,
    required this.canVote,
    required this.pending,
    required this.canDelete,
    required this.onVote,
    required this.onDelete,
  });

  final List<ClubPoll> polls;
  final bool hidden;
  final bool canVote;
  final bool pending;
  final bool canDelete;
  final void Function(String pollId, int optionIndex) onVote;
  final void Function(String pollId) onDelete;

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return const _EmptyState(
        'Rejoignez le club pour consulter ses sondages.',
      );
    }
    if (polls.isEmpty) {
      return const _EmptyState('Aucun sondage pour le moment.');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: polls.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => _PollCard(
        poll: polls[index],
        canVote: canVote,
        pending: pending,
        canDelete: canDelete,
        onVote: (option) => onVote(polls[index].id, option),
        onDelete: () => onDelete(polls[index].id),
      ),
    );
  }
}

class _PollCard extends StatefulWidget {
  const _PollCard({
    required this.poll,
    required this.canVote,
    required this.pending,
    required this.canDelete,
    required this.onVote,
    required this.onDelete,
  });

  final ClubPoll poll;
  final bool canVote;
  final bool pending;
  final bool canDelete;
  final ValueChanged<int> onVote;
  final VoidCallback onDelete;

  @override
  State<_PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<_PollCard> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    final voted = widget.poll.myVote != null;
    final closed = widget.poll.closesAt.isBefore(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.poll.question,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (widget.canDelete)
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Supprimer le sondage',
                  onPressed: widget.pending ? null : widget.onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            for (var index = 0; index < widget.poll.options.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(widget.poll.options[index].text),
                subtitle: Text('${widget.poll.options[index].votes} vote(s)'),
                leading: Icon(
                  widget.poll.myVote == index
                      ? Icons.check_circle
                      : selected == index
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                onTap: !voted && !closed && widget.canVote
                    ? () => setState(() => selected = index)
                    : null,
              ),
            if (!voted && !closed && widget.canVote)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: selected == null || widget.pending
                      ? null
                      : () => widget.onVote(selected!),
                  child: const Text('Voter'),
                ),
              )
            else if (!widget.canVote && !closed)
              const Text(
                'La participation est réservée aux membres approuvés.',
              ),
            if (closed) const Text('Sondage clôturé'),
          ],
        ),
      ),
    );
  }
}

class _DuesList extends StatelessWidget {
  const _DuesList({
    required this.dues,
    required this.hidden,
    required this.canManage,
    required this.canDelete,
    required this.onUpdatePayment,
    required this.onDelete,
  });

  final List<ClubDue> dues;
  final bool hidden;
  final bool canManage;
  final bool canDelete;
  final void Function(String dueId, String userId, String status)
  onUpdatePayment;
  final void Function(String dueId) onDelete;

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return const _EmptyState(
        'Le suivi des cotisations est réservé aux membres.',
      );
    }
    if (dues.isEmpty) {
      return const _EmptyState('Aucune cotisation enregistrée.');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: dues.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final due = dues[index];
        final amount = (due.amountCents / 100).toStringAsFixed(2);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                ListTile(
                  title: Text(due.title),
                  subtitle: Text(
                    '$amount • échéance ${MaterialLocalizations.of(context).formatMediumDate(due.dueDate.toLocal())}',
                  ),
                  trailing: canDelete
                      ? IconButton(
                          tooltip: 'Supprimer la cotisation',
                          onPressed: () => onDelete(due.id),
                          icon: const Icon(Icons.delete_outline),
                        )
                      : null,
                ),
                for (final payment in due.payments)
                  ListTile(
                    dense: true,
                    title: Text(payment.userName),
                    trailing: canManage
                        ? TextButton(
                            onPressed: payment.userId.isEmpty
                                ? null
                                : () => onUpdatePayment(
                                    due.id,
                                    payment.userId,
                                    payment.status == 'paid'
                                        ? 'pending'
                                        : 'paid',
                                  ),
                            child: Text(
                              payment.status == 'paid' ? 'Payée' : 'À régler',
                            ),
                          )
                        : Chip(
                            label: Text(switch (payment.status) {
                              'paid' => 'Payée',
                              'late' => 'En retard',
                              _ => 'À régler',
                            }),
                          ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );
}
