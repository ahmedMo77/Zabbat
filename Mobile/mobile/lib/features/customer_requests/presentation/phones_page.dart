import 'package:core_shared/core_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import '../../auth/presentation/auth_scaffold.dart';

/// The customer's contact numbers: add, edit, delete, and set the default.
/// The default number is the one pre-selected when ordering a service.
class PhonesPage extends StatefulWidget {
  const PhonesPage({super.key});
  @override
  State<PhonesPage> createState() => _PhonesPageState();
}

class _PhonesPageState extends State<PhonesPage> {
  List<ContactPhone>? _list;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await sl<ProfileRepository>().phones();
    if (!mounted) return;
    r.when(
      ok: (l) => setState(() {
        _list = l;
        _error = null;
      }),
      err: (f) => setState(() => _error = f.message),
    );
  }

  Future<void> _apply(Future<Result<List<ContactPhone>>> call) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await call;
    if (!mounted) return;
    r.when(
      ok: (l) => setState(() {
        _list = l;
        _busy = false;
      }),
      err: (f) => setState(() {
        _error = f.message;
        _busy = false;
      }),
    );
  }

  Future<void> _add() async {
    final v = await showDialog<({String phone, String label, bool isDefault})>(
      context: context,
      builder: (_) => _PhoneDialog(first: (_list ?? const []).isEmpty),
    );
    if (v == null || !mounted) return;
    await _apply(sl<ProfileRepository>().addPhone(phone: v.phone, label: v.label, isDefault: v.isDefault));
  }

  Future<void> _edit(ContactPhone p) async {
    final v = await showDialog<({String phone, String label, bool isDefault})>(
      context: context,
      builder: (_) => _PhoneDialog(existing: p),
    );
    if (v == null || !mounted) return;
    await _apply(sl<ProfileRepository>().updatePhone(p.id, phone: v.phone, label: v.label, isDefault: v.isDefault));
  }

  Future<void> _delete(ContactPhone p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تمسح الرقم؟'),
        content: Text('الرقم ${p.phone} هيتشال من أرقامك. الطلبات القديمة مش هتتأثر.', style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('امسح', style: TextStyle(color: context.z.danger))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _apply(sl<ProfileRepository>().deletePhone(p.id));
  }

  Future<void> _setDefault(ContactPhone p) =>
      _apply(sl<ProfileRepository>().updatePhone(p.id, phone: p.phone, label: p.label, isDefault: true));

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: const Text('أرقام التواصل')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _add,
        backgroundColor: context.z.primary,
        foregroundColor: context.z.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('رقم جديد'),
      ),
      body: list == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                if (_error != null) ErrorBox(_error!),
                Text(
                  'ضيف أرقامك هنا، وحدد واحد منهم يكون الافتراضي. وقت طلب الخدمة بتختار الفني يكلمك على أنهي رقم، وممكن تكتب رقم تاني للطلب ده بس.',
                  style: TextStyle(color: context.z.inkSoft, fontSize: 13, height: 1.6),
                ),
                const SizedBox(height: 14),
                if (list != null && list.isEmpty)
                  const EmptyState(
                    icon: Icons.phone_disabled_rounded,
                    title: 'مفيش أرقام لسه',
                    subtitle: 'ضيف رقم موبايلك عشان الفني يقدر يكلمك.',
                  ),
                for (final p in list ?? const <ContactPhone>[]) _PhoneCard(
                  phone: p,
                  busy: _busy,
                  onEdit: () => _edit(p),
                  onDelete: () => _delete(p),
                  onDefault: p.isDefault ? null : () => _setDefault(p),
                ),
              ],
            ),
    );
  }
}

class _PhoneCard extends StatelessWidget {
  const _PhoneCard({required this.phone, required this.busy, required this.onEdit, required this.onDelete, this.onDefault});
  final ContactPhone phone;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onDefault;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ZCard(
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r12),
              child: Icon(Icons.phone_iphone_rounded, color: context.z.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(phone.phone, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                  if (phone.isDefault) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: BorderRadius.circular(20)),
                      child: Text('افتراضي', style: TextStyle(color: context.z.primaryDark, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ]),
                if (phone.label.isNotEmpty)
                  Text(phone.label, style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
              ]),
            ),
            if (onDefault != null)
              IconButton(
                tooltip: 'خليه الافتراضي',
                onPressed: busy ? null : onDefault,
                icon: Icon(Icons.star_border_rounded, color: context.z.accent),
              ),
            PopupMenuButton<String>(
              enabled: !busy,
              icon: Icon(Icons.more_vert_rounded, color: context.z.inkSoft),
              onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                PopupMenuItem(value: 'delete', child: Text('مسح')),
              ],
            ),
          ]),
        ),
      );
}

/// Add or edit a number. Returns the number, the label and the default flag.
class _PhoneDialog extends StatefulWidget {
  const _PhoneDialog({this.existing, this.first = false});
  final ContactPhone? existing;
  final bool first;

  @override
  State<_PhoneDialog> createState() => _PhoneDialogState();
}

class _PhoneDialogState extends State<_PhoneDialog> {
  late final TextEditingController _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final TextEditingController _label = TextEditingController(text: widget.existing?.label ?? '');
  late bool _isDefault = widget.existing?.isDefault ?? widget.first;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _label.dispose();
    super.dispose();
  }

  void _save() {
    final bad = phoneError(_phone.text);
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    Navigator.pop(context, (phone: normalizePhone(_phone.text), label: _label.text.trim(), isDefault: _isDefault));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.existing == null ? 'رقم جديد' : 'تعديل الرقم'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          AppTextField(controller: _phone, label: 'الرقم', keyboardType: TextInputType.phone, icon: Icons.phone_iphone_rounded),
          AppTextField(controller: _label, label: 'اسم الرقم (البيت، الشغل...)', icon: Icons.label_outline_rounded),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _isDefault,
            // The default cannot be deleted here: another number has to be made default instead.
            onChanged: widget.existing?.isDefault == true ? null : (v) => setState(() => _isDefault = v),
            title: const Text('الرقم الافتراضي', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              widget.existing?.isDefault == true ? 'ده الافتراضي دلوقتي. عشان تغيّره، خلي رقم تاني افتراضي.' : 'بيتحدد لوحده وقت طلب الخدمة',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          if (_error != null) ErrorBox(_error!),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: _save, child: const Text('حفظ')),
        ],
      );
}
