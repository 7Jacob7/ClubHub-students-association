import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'auth_cubit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.registerMode = false});

  final bool registerMode;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: formKey,
                child: BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.registerMode ? 'Créer un compte' : 'ClubHub',
                          style: Theme.of(context).textTheme.headlineLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        if (widget.registerMode) ...[
                          TextFormField(
                            controller: nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nom complet',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                state.fieldErrors['name'] ??
                                (value == null || value.trim().length < 2
                                    ? 'Entrez au moins deux caractères'
                                    : null),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Adresse email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              state.fieldErrors['email'] ??
                              (value == null || !value.contains('@')
                                  ? 'Entrez une adresse valide'
                                  : null),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: passwordController,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          decoration: const InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: Icon(Icons.lock_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              state.fieldErrors['password'] ??
                              (value == null ||
                                      value.length <
                                          (widget.registerMode ? 10 : 1)
                                  ? widget.registerMode
                                        ? 'Le mot de passe doit contenir au moins 10 caractères'
                                        : 'Entrez votre mot de passe'
                                  : null),
                        ),
                        if (state.error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            state.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: state.loading
                              ? null
                              : () {
                                  if (!formKey.currentState!.validate()) return;
                                  final auth = context.read<AuthCubit>();
                                  if (widget.registerMode) {
                                    auth.register(
                                      nameController.text.trim(),
                                      emailController.text.trim(),
                                      passwordController.text,
                                    );
                                  } else {
                                    auth.login(
                                      emailController.text.trim(),
                                      passwordController.text,
                                    );
                                  }
                                },
                          child: state.loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  widget.registerMode
                                      ? 'Créer mon compte'
                                      : 'Se connecter',
                                ),
                        ),
                        TextButton(
                          onPressed: state.loading
                              ? null
                              : () => context.go(
                                  widget.registerMode ? '/login' : '/register',
                                ),
                          child: Text(
                            widget.registerMode
                                ? 'J’ai déjà un compte'
                                : 'Créer un compte',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
