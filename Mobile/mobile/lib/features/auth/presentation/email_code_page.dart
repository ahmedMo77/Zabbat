import 'dart:async';

import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import 'auth_cubit.dart';
import 'auth_scaffold.dart';

/// Confirms the code sent at sign-up. Same shape as the forgot-password code screen: one code
/// field, a resend button that waits before it can be used again, and the email it went to.
class EmailCodePage extends StatefulWidget {
  const EmailCodePage({super.key, required this.email});
  final String email;
  @override
  State<EmailCodePage> createState() => _EmailCodePageState();
}

class _EmailCodePageState extends State<EmailCodePage> {
  static const _resendWait = 60;

  final _code = TextEditingController();
  Timer? _timer;
  int _secondsLeft = _resendWait;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendWait);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0;
      });
      if (_secondsLeft == 0) t.cancel();
    });
  }

  Future<void> _confirm() async {
    final code = _code.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'اكتب الكود اللي وصلك على الإيميل');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    await sl<AuthCubit>().confirmRegistration(widget.email, code);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final r = await sl<AuthRepository>().resendRegistrationCode(widget.email);
    if (!mounted) return;
    r.when(
      ok: (_) => setState(() {
        _busy = false;
        _info = 'بعتنالك كود جديد على ${widget.email}';
        _startCountdown();
      }),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: sl<AuthCubit>(),
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            final error = _error ?? state.error;
            return AuthScaffold(
              title: 'أكد إيميلك',
              subtitle: 'بعتنالك كود على ${widget.email}',
              onBack: () => context.go('/register'),
              children: [
                AppTextField(
                  controller: _code,
                  label: 'كود التحقق',
                  keyboardType: TextInputType.number,
                  icon: Icons.password_rounded,
                ),
                if (_info != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_info!, style: TextStyle(color: context.z.primaryDark, height: 1.55, fontSize: 13)),
                  ),
                if (error != null) ErrorBox(error),
                if (state.errorCode == 'email_already_confirmed')
                  AppButton(label: 'الدخول بحسابي', onPressed: () => context.go('/login'))
                else
                  AppButton(label: 'تأكيد', loading: _busy || state.loading, onPressed: _confirm),
                const SizedBox(height: 8),
                AppButton(
                  label: _secondsLeft > 0 ? 'ابعت الكود تاني بعد $_secondsLeft ث' : 'ابعت الكود تاني',
                  outlined: true,
                  onPressed: _secondsLeft > 0 || _busy ? null : _resend,
                ),
                const SizedBox(height: 14),
                Text(
                  'الكود بيتبعت على إيميلك. لو ملقيتوش، بص في الـ spam أو ابعته تاني بعد شوية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.z.inkSoft, height: 1.6, fontSize: 13),
                ),
              ],
            );
          },
        ),
      );
}
