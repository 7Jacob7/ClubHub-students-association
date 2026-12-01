import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_cubit.dart';
import '../domain/club.dart';
import 'club_list_bloc.dart';

class ClubsScreen extends StatefulWidget {
  const ClubsScreen({super.key});

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  final _searchController = TextEditingController();
  final _categoryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _categoryController.text =
        context.read<ClubListBloc>().state.category ?? '';
    context.read<ClubListBloc>().add(const ClubListRequested());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _search(ClubListState state, String search) {
    context.read<ClubListBloc>().add(
      ClubSearchChanged(
        search: search,
        category: state.category,
        sort: state.sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFF173F35),
              child: Text(
                'C',
                style: TextStyle(
                  color: Color(0xFFF5F2ED),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(width: 10),
            Text('ClubHub'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: () => context.read<AuthCubit>().logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await context.push<Club>('/clubs/new');
          if (created != null && context.mounted) {
            final state = context.read<ClubListBloc>().state;
            context.read<ClubListBloc>().add(
              ClubListRequested(
                search: state.search,
                category: state.category,
                sort: state.sort,
              ),
            );
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Créer un club'),
      ),
      body: BlocBuilder<ClubListBloc, ClubListState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => _search(state, value),
                      decoration: const InputDecoration(
                        hintText: 'Rechercher un club',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _categoryController,
                            onChanged: (value) =>
                                context.read<ClubListBloc>().add(
                                  ClubSearchChanged(
                                    search: state.search,
                                    category: value.trim().isEmpty
                                        ? null
                                        : value.trim(),
                                    sort: state.sort,
                                  ),
                                ),
                            decoration: const InputDecoration(
                              labelText: 'Filtrer par catégorie',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: state.sort,
                            decoration: const InputDecoration(
                              labelText: 'Trier par',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'name',
                                child: Text('Nom'),
                              ),
                              DropdownMenuItem(
                                value: 'newest',
                                child: Text('Plus récents'),
                              ),
                            ],
                            onChanged: (sort) {
                              if (sort == null) return;
                              context.read<ClubListBloc>().add(
                                ClubListRequested(
                                  search: state.search,
                                  category: state.category,
                                  sort: sort,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (state.error != null)
                MaterialBanner(
                  content: Text(state.error!),
                  leading: const Icon(Icons.cloud_off_outlined),
                  actions: [
                    TextButton(
                      onPressed: () => context.read<ClubListBloc>().add(
                        ClubListRequested(
                          search: state.search,
                          category: state.category,
                          sort: state.sort,
                        ),
                      ),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              if (state.loading && state.items.isEmpty)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.items.isEmpty && state.error == null)
                const Expanded(
                  child: Center(child: Text('Aucun club ne correspond.')),
                )
              else
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<ClubListBloc>().add(
                        ClubListRequested(
                          search: state.search,
                          category: state.category,
                          sort: state.sort,
                        ),
                      );
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: state.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final club = state.items[index];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            onTap: () =>
                                context.push('/clubs/${club.id}', extra: club),
                            leading: CircleAvatar(
                              child: Text(
                                club.name.substring(0, 1).toUpperCase(),
                              ),
                            ),
                            title: Text(club.name),
                            subtitle: Text(
                              club.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Chip(label: Text(club.category)),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
