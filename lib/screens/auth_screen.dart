import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/branded_loader.dart';
import '../widgets/app_toast.dart';
import 'home_shell.dart';

enum AuthMode { login, register, recovery }

class AuthScreen extends StatefulWidget {
  final AuthMode initialMode;

  const AuthScreen({super.key, this.initialMode = AuthMode.login});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();

  late AuthMode _mode = widget.initialMode;
  bool _loading = false;
  bool _showPassword = false;
  String? _message;
  bool _messageError = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _setMode(AuthMode mode) {
    setState(() {
      _mode = mode;
      _message = null;
    });
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label es obligatorio' : null;

  String? _emailValidator(String? value) {
    final required = _required(value, 'El email');
    if (required != null) return required;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())
        ? null
        : 'Introduce un email válido';
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Invalid login')) return 'Email o contraseña incorrectos.';
    if (text.contains('already registered')) return 'Este email ya está registrado.';
    if (text.contains('network') || text.contains('Socket')) {
      return 'No hay conexión. Inténtalo de nuevo.';
    }
    return text.replaceFirst('AuthException: ', '');
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_mode == AuthMode.register && _password.text != _confirm.text) {
      setState(() {
        _message = 'Las contraseñas no coinciden';
        _messageError = true;
      });
      return;
    }

    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      if (_mode == AuthMode.recovery) {
        await _auth.recoverPassword(_email.text);
        if (mounted) {
          setState(() {
            _message = 'Revisa tu correo para restablecer el acceso.';
            _messageError = false;
          });
          AppToast.show(
            context,
            'Revisa tu correo para restablecer el acceso.',
            type: AppToastType.success,
          );
        }
      } else if (_mode == AuthMode.register) {
        final response = await _auth.register(
          email: _email.text,
          password: _password.text,
          displayName: _name.text,
        );
        if (mounted) {
          setState(() {
            _message = response.session == null
                ? 'Cuenta creada. Confirma tu email para continuar.'
                : 'Cuenta creada correctamente.';
            _messageError = false;
          });
          AppToast.show(
            context,
            response.session == null
                ? 'Cuenta creada. Confirma tu email para continuar.'
                : 'Cuenta creada correctamente.',
            type: AppToastType.success,
          );
          if (response.session != null) {
            await _finishAuthentication();
          }
        }
      } else {
        await _auth.login(email: _email.text, password: _password.text);
        if (mounted) {
          AppToast.show(
            context,
            'Sesión iniciada correctamente.',
            type: AppToastType.success,
          );
          await _finishAuthentication();
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = _friendlyError(error);
          _messageError = true;
        });
        AppToast.show(
          context,
          _friendlyError(error),
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _finishAuthentication() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('guest_mode');
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    }
  }

  Future<void> _guest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_mode', true);
    if (mounted) {
      AppToast.show(
        context,
        'Entraste como invitado. Algunas funciones estarán limitadas.',
        type: AppToastType.info,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    }
  }

  InputDecoration _field(String label, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.limeGreen, width: 2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final recovery = _mode == AuthMode.recovery;
    final register = _mode == AuthMode.register;
    final fields = <Widget>[
      if (register) ...[
        TextFormField(
          controller: _name,
          validator: (value) => _required(value, 'El nombre'),
          decoration: _field('Nombre completo', Icons.person_outline_rounded),
        ),
        const SizedBox(height: 14),
      ],
      TextFormField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        validator: _emailValidator,
        decoration: _field('Email', Icons.mail_outline_rounded),
      ),
      if (!recovery) ...[
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: !_showPassword,
          validator: (value) => value == null || value.length < 6
              ? 'Usa al menos 6 caracteres'
              : null,
          decoration: _field(
            'Contraseña',
            Icons.lock_outline_rounded,
            suffix: IconButton(
              icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
        ),
        if (register) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirm,
            obscureText: true,
            validator: (value) => _required(value, 'Confirmar contraseña'),
            decoration: _field('Confirmar contraseña', Icons.lock_reset_rounded),
          ),
        ],
      ],
      if (_message != null) ...[
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            _message!,
            style: TextStyle(
              color: _messageError ? AppColors.unavailable : AppColors.charcoal,
            ),
          ),
        ),
      ],
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const BrandedLoader(size: 24)
              : Text(recovery ? 'Enviar enlace' : register ? 'Crear cuenta' : 'Iniciar sesión'),
        ),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  const BrandLogo(height: 48),
                  const SizedBox(height: 20),
                  Text(
                    recovery ? 'Recupera tu acceso' : register ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(key: _formKey, child: Column(children: fields)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => _setMode(recovery ? AuthMode.login : AuthMode.recovery),
                    child: Text(recovery ? 'Volver a iniciar sesión' : '¿Olvidaste tu contraseña?'),
                  ),
                  if (!recovery)
                    TextButton(
                      onPressed: () => _setMode(register ? AuthMode.login : AuthMode.register),
                      child: Text(register ? 'Ya tengo una cuenta · Iniciar sesión' : '¿No tienes cuenta? Regístrate'),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _guest,
                    icon: const Icon(Icons.explore_outlined),
                    label: const Text('Continuar como invitado'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
