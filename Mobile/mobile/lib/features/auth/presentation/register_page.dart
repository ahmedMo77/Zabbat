import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import 'auth_scaffold.dart';
import 'auth_cubit.dart';

/// Register a new customer: name, email, password. The backend sends a code to that email, so
/// this screen hands over to the code screen and the account is only live once it is confirmed.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  String? _localError;

  @override
  void dispose() {
    for (final c in [_name, _email, _pass]) {
      c.dispose();
    }
    for (final f in [_nameFocus, _emailFocus, _passFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  /// No field may be empty when the request goes out; the message names the field and focus moves to it.
  /// The name and the email are trimmed before sending; the password is sent exactly as typed.
  void _submit() {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) return _fail('اكتب الاسم', _nameFocus);
    if (email.isEmpty) return _fail('اكتب الإيميل', _emailFocus);
    if (_pass.text.isEmpty) return _fail('اكتب الباسورد', _passFocus);
    if (name.length < 3) return _fail('الاسم لازم 3 حروف على الأقل', _nameFocus);
    final bad = emailError(email) ?? passwordError(_pass.text, forNew: true);
    if (bad != null) return _fail(bad, emailError(email) != null ? _emailFocus : _passFocus);
    setState(() => _localError = null);
    sl<AuthCubit>().register(RegisterData(name: name, email: email, password: _pass.text));
  }

  void _fail(String message, FocusNode field) {
    setState(() => _localError = message);
    field.requestFocus();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: sl<AuthCubit>(),
        child: BlocListener<AuthCubit, AuthState>(
          listenWhen: (prev, next) => next.pendingEmail != null && next.pendingEmail != prev.pendingEmail,
          listener: (context, state) =>
              context.push('/verify-email?email=${Uri.encodeComponent(state.pendingEmail!)}'),
          child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            final error = _localError ?? state.error;
            return AuthScaffold(
              title: 'حساب عميل جديد',
              subtitle: 'دقيقة واحدة وتطلب أول خدمة',
              onBack: () => context.go('/login'),
              children: [
                AppTextField(controller: _name, focusNode: _nameFocus, label: 'الاسم', icon: Icons.badge_outlined),
                AppTextField(controller: _email, focusNode: _emailFocus, label: 'الإيميل', keyboardType: TextInputType.emailAddress, icon: Icons.mail_outline_rounded),
                AppTextField(controller: _pass, focusNode: _passFocus, label: 'الباسورد', obscure: true, icon: Icons.lock_outline_rounded),
                if (error != null) ErrorBox(error),
                AppButton(label: 'تسجيل', loading: state.loading, onPressed: _submit),
                const SizedBox(height: 12),
                Text(
                  'هنبعتلك كود على إيميلك تأكّد بيه الحساب. بعد كده تقدر تضيف أرقامك من حسابك وتختار الرقم اللي الفني يكلمك عليه.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.z.inkSoft, height: 1.6, fontSize: 13),
                ),
              ],
            );
          },
        ),
        ),
      );
}
