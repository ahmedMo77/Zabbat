import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../auth/presentation/auth_scaffold.dart';

/// My details: the customer edits his name and default address directly,
/// and changes his email after a verification code (the email is the login identity).
/// Contact numbers now have their own page because a customer can have more than one number.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  List<ContactPhone> _phones = const [];
  bool _saving = false;
  String? _error;
  String? _done;

  AppUser get _user => sl<AuthCubit>().state.user!;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _user.name);
    _address = TextEditingController(text: _user.defaultAddress);
    _loadPhones();
  }

  Future<void> _loadPhones() async {
    final r = await sl<ProfileRepository>().phones();
    if (!mounted) return;
    r.when(ok: (l) => setState(() => _phones = l), err: (_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 3) {
      setState(() {
        _error = 'الاسم لازم 3 حروف على الأقل';
        _done = null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _done = null;
    });
    final r = await sl<ProfileRepository>().updateProfile(fullName: name, defaultAddress: _address.text.trim());
    if (!mounted) return;
    r.when(
      ok: (u) {
        sl<AuthCubit>().applyUser(u);
        setState(() {
          _saving = false;
          _done = 'تم حفظ بياناتك';
        });
      },
      err: (f) => setState(() {
        _saving = false;
        _error = f.message;
      }),
    );
  }

  Future<void> _changeEmail() async {
    final updated = await showDialog<AppUser>(context: context, builder: (_) => _ChangeEmailDialog(current: _user.email));
    if (updated != null && mounted) {
      sl<AuthCubit>().applyUser(updated);
      setState(() {
        _error = null;
        _done = 'تم تغيير الإيميل';
      });
    }
  }

  Future<void> _openPhones() async {
    await context.push('/customer/phones');
    if (mounted) await _loadPhones();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final def = _phones.where((p) => p.isDefault).firstOrNull ?? (_phones.isEmpty ? null : _phones.first);
    return Scaffold(
      appBar: AppBar(title: const Text('بياناتي')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ZCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الاسم والعنوان', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 12),
              AppTextField(controller: _name, label: 'الاسم', icon: Icons.person_outline_rounded),
              const SizedBox(height: 10),
              AppTextField(controller: _address, label: 'العنوان الافتراضي', icon: Icons.location_on_outlined, maxLines: 2),
              if (_error != null) ...[
                const SizedBox(height: 10),
                ErrorBox(_error!),
              ],
              if (_done != null) ...[
                const SizedBox(height: 10),
                Text(_done!, style: TextStyle(color: context.z.primaryDark, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 14),
              AppButton(label: 'حفظ التعديلات', loading: _saving, onPressed: _saving ? null : _save),
            ]),
          ),
          const SizedBox(height: 12),
          _Row(
            icon: Icons.phone_iphone_rounded,
            title: 'أرقام التواصل',
            value: def?.phone ?? 'مفيش أرقام لسه',
            hint: def == null ? 'ضيف رقم عشان الفني يقدر يكلمك' : '${def.label.isEmpty ? 'الرقم الافتراضي' : def.label} · الفني بيكلمك عليه',
            onTap: _openPhones,
          ),
          _Row(
            icon: Icons.alternate_email_rounded,
            title: 'الإيميل',
            value: user.email,
            hint: 'هو كمان طريقة دخولك',
            onTap: _changeEmail,
          ),
          _Row(
            icon: Icons.lock_reset_rounded,
            title: 'الباسورد',
            value: 'تغيير باسورد حسابك',
            hint: 'محتاج تكتب الباسورد الحالي',
            onTap: () => context.push('/change-password'),
          ),
          const SizedBox(height: 8),
          Text(
            'تغيير الإيميل محتاج كود تحقق بنبعته على الإيميل الجديد، عشان نضمن إنه بتاعك. أرقام التواصل بتتغير من صفحتها من غير كود.',
            style: TextStyle(color: context.z.inkSoft, fontSize: 13, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.value, required this.hint, required this.onTap});
  final IconData icon;
  final String title;
  final String value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ZCard(
          onTap: onTap,
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r12), child: Icon(icon, color: context.z.primary)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text(value, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(hint, style: TextStyle(color: context.z.inkSoft, fontSize: 12)),
              ]),
            ),
            Text('تغيير', style: TextStyle(color: context.z.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}

/// Two steps: type the new email and send the code, then type the code.
class _ChangeEmailDialog extends StatefulWidget {
  const _ChangeEmailDialog({required this.current});
  final String current;
  @override
  State<_ChangeEmailDialog> createState() => _ChangeEmailDialogState();
}

class _ChangeEmailDialogState extends State<_ChangeEmailDialog> {
  final _value = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _value.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _validate() {
    final v = _value.text.trim();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(v)) return 'الإيميل مش صحيح';
    if (v.toLowerCase() == widget.current.toLowerCase()) return 'ده إيميلك الحالي';
    return null;
  }

  Future<void> _request() async {
    final bad = _validate();
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final repo = sl<ProfileRepository>();
    final value = _value.text.trim();
    final r = await repo.requestEmailChange(value);
    if (!mounted) return;
    r.when(
      ok: (c) => setState(() {
        _busy = false;
        _sent = true;
        _info = 'بعتنالك كود على $value. الكود صالح ${c.expiresInMinutes} دقيقة.';
      }),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'اكتب الكود اللي وصلك');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = sl<ProfileRepository>();
    final value = _value.text.trim();
    final r = await repo.verifyEmailChange(value, code);
    if (!mounted) return;
    r.when(
      ok: (u) => Navigator.pop(context, u),
      err: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('تغيير الإيميل'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('الحالي: ${widget.current}', style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
          const SizedBox(height: 12),
          AppTextField(controller: _value, label: 'الإيميل الجديد', icon: Icons.alternate_email_rounded, enabled: !_sent),
          if (_sent) ...[
            const SizedBox(height: 10),
            AppTextField(controller: _code, label: 'كود التحقق', icon: Icons.password_rounded),
          ],
          if (_info != null) ...[
            const SizedBox(height: 10),
            Text(_info!, style: TextStyle(color: context.z.primaryDark, fontSize: 13, height: 1.5)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            ErrorBox(_error!),
          ],
        ]),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('إلغاء')),
          if (!_sent)
            TextButton(onPressed: _busy ? null : _request, child: Text(_busy ? 'بيبعت...' : 'ابعت الكود'))
          else ...[
            TextButton(onPressed: _busy ? null : _request, child: const Text('إعادة الإرسال')),
            TextButton(onPressed: _busy ? null : _verify, child: Text(_busy ? 'بيتحقق...' : 'تأكيد')),
          ],
        ],
      );
}
