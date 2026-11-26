import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/auth/domain/auth_failure.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _name.text = user?.name ?? '';
    _phone.text = user?.phone ?? '';
    _email.text = user?.email ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    final repository = ref.read(authRepositoryProvider);
    setState(() => _busy = true);
    try {
      if (user != null) {
        if (_name.text.trim().length < 2) {
          _show('Укажите имя');
          return;
        }
        await repository.updateProfile(name: _name.text, phone: _phone.text);
        if (!mounted) return;
        _show('Профиль сохранён');
        context.go('/profile');
        return;
      }
      if (!_email.text.contains('@') || _password.text.length < 6) {
        _show('Укажите почту и пароль не короче 6 символов');
        return;
      }
      if (_register) {
        await repository.registerWithEmail(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
        );
      } else {
        await repository.signInWithEmail(
          email: _email.text,
          password: _password.text,
        );
      }
      if (!mounted) return;
      context.go('/map');
    } on AuthFailure catch (error) {
      _show(error.message);
    } on Object {
      _show('Не удалось связаться с сервером. Проверьте интернет.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    final user = ref.watch(currentUserProvider);
    final editing = user != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Профиль' : 'Вход')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            editing
                ? 'Имя и телефон видны в ваших объявлениях.'
                : AppBackend.isReady
                ? 'Войдите по почте и паролю, чтобы публиковать объявления и писать авторам.'
                : 'Сервер сейчас недоступен. Карта и лента показывают сохранённую копию. Вход заработает, когда сервер снова будет доступен.',
            style: TextStyle(
              color: AppColors.ink.withValues(alpha: 0.7),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          if (editing || _register) ...[
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Имя'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Телефон'),
            ),
            const SizedBox(height: 12),
          ],
          if (!editing) ...[
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Почта'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: _register
                  ? const [AutofillHints.newPassword]
                  : const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Пароль'),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(
              _busy
                  ? 'Подождите…'
                  : editing
                  ? 'Сохранить'
                  : _register
                  ? 'Зарегистрироваться'
                  : 'Войти',
            ),
          ),
          TextButton(
            onPressed: () => context.push('/data-policy'),
            child: const Text('Политика данных'),
          ),
          if (!editing)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _register = !_register),
              child: Text(
                _register
                    ? 'Уже есть аккаунт? Войти'
                    : 'Нет аккаунта? Зарегистрироваться',
              ),
            ),
        ],
      ),
    );
  }
}
