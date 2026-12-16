import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import 'auth_scaffold.dart';

/// Change password while signed in: current password plus the new one twice.
/// Works for customer and technician (the technician changes the password the admin sent him).
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _current = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _done;

  @override
  void dispose() {
    for (final c in [_current, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final bad = _current.text.isEmpty
        ? 'اكتب الباسورد الحالي'
        : passwordError(_pass.text, forNew: true) ?? (_pass.text != _pass2.text ? 'الباسوردين مش زي بعض' : null);
    if (bad != null) {
      setState(() {
        _error = bad;
        _done = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    final r = await sl<AuthRepository>().changePassword(currentPassword: _current.text, newPassword: _pass.text);
    if (!mounted) return;
    r.when(
      ok: (_) => setState(() {
        _busy = false;
        _done = 'تم تغيير الباسورد. استخدم الجديد من المرة الجاية.';
        _current.clear();
        _pass.clear();
        _pass2.clear();
      }),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        title: 'تغيير الباسورد',
        subtitle: 'خلي باسوردك حاجة تعرفها لوحدك',
        onBack: () => context.pop(),
        children: [
          AppTextField(controller: _current, label: 'الباسورد الحالي', obscure: true, icon: Icons.lock_outline_rounded),
          AppTextField(controller: _pass, label: 'الباسورد الجديد', obscure: true, icon: Icons.lock_reset_rounded),
          AppTextField(controller: _pass2, label: 'الباسورد الجديد تاني', obscure: true, icon: Icons.lock_reset_rounded),
          if (_error != null) ErrorBox(_error!),
          if (_done != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_done!, style: TextStyle(color: context.z.primaryDark, fontWeight: FontWeight.w700, height: 1.5)),
            ),
          AppButton(label: 'تغيير الباسورد', loading: _busy, onPressed: _submit),
        ],
      );
}
