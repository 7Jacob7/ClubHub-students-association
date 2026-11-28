import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dependency_injection.dart';
import 'club_create_cubit.dart';

class CreateClubScreen extends StatelessWidget {
  const CreateClubScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getClubCreateCubit(),
    child: const _CreateClubForm(),
  );
}

class _CreateClubForm extends StatefulWidget {
  const _CreateClubForm();

  @override
  State<_CreateClubForm> createState() => _CreateClubFormState();
}

class _CreateClubFormState extends State<_CreateClubForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController();
  bool _isPrivate = true;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<ClubCreateCubit, ClubCreateState>(
        listenWhen: (previous, current) => current.club != null,
        listener: (context, state) => context.pop(state.club),
        child: Scaffold(
          appBar: AppBar(title: const Text('Créer un club')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: BlocBuilder<ClubCreateCubit, ClubCreateState>(
                  builder: (context, state) => Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Nom du club',
                            border: const OutlineInputBorder(),
                            errorText: state.fieldErrors['name'],
                          ),
                          validator: (value) =>
                              value == null || value.trim().length < 2
                              ? 'Entrez au moins deux caractères'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _description,
                          minLines: 3,
                          maxLines: 6,
                          decoration: InputDecoration(
                            labelText: 'Description',
                            alignLabelWithHint: true,
                            border: const OutlineInputBorder(),
                            errorText: state.fieldErrors['description'],
                          ),
                          validator: (value) =>
                              value == null || value.trim().length < 10
                              ? 'Décrivez le club en au moins 10 caractères'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _category,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Catégorie',
                            border: const OutlineInputBorder(),
                            errorText: state.fieldErrors['category'],
                          ),
                          validator: (value) =>
                              value == null || value.trim().length < 2
                              ? 'Entrez une catégorie'
                              : null,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Club privé'),
                          subtitle: const Text(
                            'Les annonces seront visibles uniquement par les membres approuvés.',
                          ),
                          value: _isPrivate,
                          onChanged: state.loading
                              ? null
                              : (value) => setState(() => _isPrivate = value),
                        ),
                        if (state.error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: state.loading
                              ? null
                              : () {
                                  if (!_formKey.currentState!.validate()) {
                                    return;
                                  }
                                  context.read<ClubCreateCubit>().create(
                                    name: _name.text.trim(),
                                    description: _description.text.trim(),
                                    category: _category.text.trim(),
                                    isPrivate: _isPrivate,
                                  );
                                },
                          child: state.loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Créer le club'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
