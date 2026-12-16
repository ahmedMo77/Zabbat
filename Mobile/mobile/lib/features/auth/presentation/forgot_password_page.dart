import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import 'auth_scaffold.dart';

/// Password reset by email: we send a code to the email, then code plus new password.
/// Works for customer and technician, reached from the login screen.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  bool _sent = false;
  bool _busy = false;
  bool _done = false;
  String? _error;
  String? _info;
  String? _devCode;

  @override
  void dispose() {
    for (final c in [_email, _code, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _request() async {
    final bad = emailError(_email.text);
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final r = await sl<AuthRepository>().requestPasswordReset(_email.text.trim());
    if (!mounted) return;
    r.when(
      ok: (c) => setState(() {
        _busy = false;
        _sent = true;
        _devCode = kDebugMode ? c.devCode : null;
        _info = 'لو الإيميل ده مسجّل عندنا، هيوصلك كود. الكود صالح ${c.expiresInMinutes} دقيقة.';
      }),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  Future<void> _submit() async {
    final badCode = _code.text.trim().length < 4 ? 'اكتب الكود اللي وصلك' : passwordError(_pass.text, forNew: true);
    final bad = badCode ?? (_pass.text != _pass2.text ? 'الباسوردين مش زي بعض' : null);
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await sl<AuthRepository>().resetPassword(
      email: _email.text.trim(),
      code: _code.text.trim(),
      newPassword: _pass.text,
    );
    if (!mounted) return;
    r.when(
      ok: (_) => setState(() {
        _busy = false;
        _done = true;
        _info = null;
      }),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return AuthScaffold(
        title: 'تم تغيير الباسورد',
        subtitle: 'ادخل بالباسورد الجديد',
        onBack: () => context.go('/login'),
        children: [
          Icon(Icons.check_circle_rounded, color: context.z.primary, size: 64),
          const SizedBox(height: 12),
          const Text('باسورد حسابك اتغيّر. سجّل دخولك بالإيميل والباسورد الجديد.', textAlign: TextAlign.center, style: TextStyle(height: 1.6)),
          const SizedBox(height: 20),
          AppButton(label: 'رجوع للدخول', onPressed: () => context.go('/login')),
        ],
      );
    }
    return AuthScaffold(
      title: 'نسيت الباسورد؟',
      subtitle: 'هنبعتلك كود على إيميلك',
      onBack: () => context.go('/login'),
      children: [
        AppTextField(
          controller: _email,
          label: 'الإيميل',
          keyboardType: TextInputType.emailAddress,
          icon: Icons.mail_outline_rounded,
          enabled: !_sent,
        ),
        if (_sent) ...[
          AppTextField(controller: _code, label: 'كود التحقق', keyboardType: TextInputType.number, icon: Icons.password_rounded),
          AppTextField(controller: _pass, label: 'الباسورد الجديد', obscure: true, icon: Icons.lock_outline_rounded),
          AppTextField(controller: _pass2, label: 'الباسورد الجديد تاني', obscure: true, icon: Icons.lock_outline_rounded),
        ],
        if (_info != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_info!, style: TextStyle(color: context.z.primaryDark, height: 1.55, fontSize: 13)),
          ),
        if (_devCode != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('كود التطوير: $_devCode', style: TextStyle(color: context.z.inkSoft, fontSize: 12)),
          ),
        if (_error != null) ErrorBox(_error!),
        if (!_sent)
          AppButton(label: 'ابعت الكود', loading: _busy, onPressed: _request)
        else ...[
          AppButton(label: 'تغيير الباسورد', loading: _busy, onPressed: _submit),
          const SizedBox(height: 8),
          AppButton(label: 'ماجاش الكود؟ ابعته تاني', outlined: true, loading: _busy, onPressed: _request),
        ],
      ],
    );
  }
}
