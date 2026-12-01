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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final form = ConstrainedBox(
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
                          Container(
                            height: 54,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF173F35),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Text(
                              'ClubHub',
                              style: TextStyle(
                                color: Color(0xFFF5F2ED),
                                fontSize: 20,
                                letterSpacing: -0.4,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            widget.registerMode
                                ? 'Créer un compte'
                                : 'Connectez-vous',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.registerMode
                                ? 'Rejoignez la vie de votre campus.'
                                : 'Retrouvez vos associations.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF68766F)),
                          ),
                          const SizedBox(height: 28),
                          if (widget.registerMode) ...[
                            TextFormField(
                              controller: nameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Nom complet',
                                prefixIcon: Icon(Icons.person_outline),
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
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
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
                                    widget.registerMode
                                        ? '/login'
                                        : '/register',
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
            );

            if (!wide) {
              return Center(child: form);
            }

            return Row(
              children: [
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(18),
                    padding: const EdgeInsets.all(52),
                    decoration: BoxDecoration(
                      color: const Color(0xFF173F35),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Votre campus,\nvos communautés.',
                          style: TextStyle(
                            color: Color(0xFFF5F2ED),
                            fontSize: 46,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2,
                          ),
                        ),
                        SizedBox(height: 20),
                        Text(
                          'Découvrez, participez et faites grandir les associations étudiantes.',
                          style: TextStyle(
                            color: Color(0xFFC6D3CB),
                            fontSize: 16,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: Center(child: form)),
              ],
            );
          },
        ),
      ),
    );
  }
}
