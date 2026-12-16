import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import 'auth_cubit.dart';
import 'auth_scaffold.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  String? _localError;
  String _lastEmail = '';

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  /// An empty field never reaches the API: the message names the field and focus moves to it.
  /// The email is trimmed before sending; the password is sent exactly as typed.
  void _submit() {
    final email = _email.text.trim();
    if (email.isEmpty) return _fail('اكتب الإيميل', _emailFocus);
    if (_pass.text.isEmpty) return _fail('اكتب الباسورد', _passFocus);
    final bad = emailError(email) ?? passwordError(_pass.text);
    if (bad != null) return _fail(bad, emailError(email) != null ? _emailFocus : _passFocus);
    setState(() => _localError = null);
    _lastEmail = email;
    sl<AuthCubit>().login(email, _pass.text);
  }

  void _fail(String message, FocusNode field) {
    setState(() => _localError = message);
    field.requestFocus();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: sl<AuthCubit>(),
        child: BlocListener<AuthCubit, AuthState>(
          listenWhen: (prev, next) => next.errorCode == 'email_not_verified' && prev.errorCode != next.errorCode,
          listener: (context, state) =>
              context.push('/verify-email?email=${Uri.encodeComponent(_lastEmail)}'),
          child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) => AuthScaffold(
            title: 'أهلاً بيك',
            subtitle: 'هنظّبطهالك',
            children: [
              AppTextField(controller: _email, focusNode: _emailFocus, label: 'الإيميل', keyboardType: TextInputType.emailAddress, icon: Icons.mail_outline_rounded),
              AppTextField(controller: _pass, focusNode: _passFocus, label: 'الباسورد', obscure: true, icon: Icons.lock_outline_rounded),
              if (_localError != null || state.error != null) ErrorBox(_localError ?? state.error!),
              const SizedBox(height: 4),
              AppButton(label: 'دخول', loading: state.loading, onPressed: _submit),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(onPressed: () => context.push('/forgot-password'), child: const Text('نسيت الباسورد؟')),
              ),
              const SizedBox(height: 8),
              AppButton(label: 'عميل جديد؟ سجّل حساب', outlined: true, onPressed: () => context.go('/register')),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: context.z.accentSoft, borderRadius: Z.r16),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.engineering_rounded, color: context.z.accent),
                  SizedBox(width: 10),
                  Expanded(child: Text('أنت فني؟ حسابك بتعمله الإدارة وبتبعتلك بياناته. مفيش تسجيل للفنيين من هنا.', style: TextStyle(height: 1.5))),
                ]),
              ),
            ],
          ),
        ),
        ),
      );
}
