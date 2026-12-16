import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/fees.dart';
import '../../../core/format.dart';
import '../../auth/presentation/auth_cubit.dart';

/// Request a service: trade, problem, address, contact number, then confirm.
class CreateRequestPage extends StatefulWidget {
  const CreateRequestPage({super.key, this.initialService});
  final String? initialService;
  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  List<String> _types = const [];
  String? _type;
  String? _loadError;
  List<UserAddress> _addresses = const [];
  List<ContactPhone> _phones = const [];
  AppSettings? _settings;
  String? _addressId; // null = عنوان جديد
  String? _phoneId; // null = رقم جديد للطلب ده
  bool _saveNewPhone = true;
  final _details = TextEditingController();
  final _address = TextEditingController();
  final _newPhone = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = sl<AuthCubit>().state.user!;
    final r = await sl<RequestRepository>().activeServices();
    final addrs = await sl<ProfileRepository>().addresses(user.id);
    final phonesR = await sl<ProfileRepository>().phones();
    final settings = await sl<SettingsRepository>().settings();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _addresses = addrs;
      _addressId = addrs.isEmpty ? null : addrs.first.id;
      phonesR.when(ok: (l) => _phones = l, err: (_) => _phones = const []);
      final def = _phones.where((p) => p.isDefault).firstOrNull ?? (_phones.isEmpty ? null : _phones.first);
      _phoneId = def?.id;
      r.when(
        ok: (list) {
          _types = list;
          _type = list.contains(widget.initialService) ? widget.initialService : (list.isEmpty ? null : list.first);
        },
        err: (f) => _loadError = f.message,
      );
    });
  }

  @override
  void dispose() {
    _details.dispose();
    _address.dispose();
    _newPhone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final type = _type;
    final addr = _addressId == null ? _address.text.trim() : _addresses.firstWhere((a) => a.id == _addressId).text;
    final savedPhone = _phoneId == null ? null : _phones.firstWhere((p) => p.id == _phoneId).phone;
    if (type == null) return;
    if (_details.text.trim().isEmpty) return setState(() => _error = 'اكتب المشكلة بشكل مختصر');
    if (addr.isEmpty) return setState(() => _error = 'اكتب العنوان بالتفاصيل');
    if (savedPhone == null) {
      final bad = phoneError(_newPhone.text);
      if (bad != null) return setState(() => _error = bad);
    }
    final contactPhone = savedPhone ?? normalizePhone(_newPhone.text);
    setState(() {
      _sending = true;
      _error = null;
    });

    // If he typed a new number and chose to save it, we add it to his numbers first.
    if (savedPhone == null && _saveNewPhone) {
      await sl<ProfileRepository>().addPhone(phone: contactPhone, label: '', isDefault: _phones.isEmpty);
    }

    final user = sl<AuthCubit>().state.user!;
    final r = await sl<RequestRepository>().createRequest(
      customer: user,
      serviceType: type,
      details: _details.text.trim(),
      address: addr,
      contactPhone: contactPhone,
    );
    if (!mounted) return;
    final failure = r.when(ok: (_) => null, err: (f) => f.message);
    if (failure != null) {
      setState(() {
        _sending = false;
        _error = failure;
      });
      return;
    }
    setState(() => _sending = false);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          const HeroArt(ArtKind.technician, size: 150),
          const Text('وصلنا طلبك', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('الإدارة هتختارلك أنسب فني، وهيكلمك على $contactPhone. تابع التفاصيل في طلباتي.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, height: 1.5)),
          const SizedBox(height: 16),
          AppButton(label: 'تمام', onPressed: () => Navigator.pop(ctx)),
        ]),
      ),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('طلب خدمة')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
          const _Step('1', 'اختار المهنة'),
          if (_loadError != null) Text(_loadError!, style: TextStyle(color: context.z.danger)),
          if (_types.isEmpty && _loadError == null) const LinearProgressIndicator(),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in _types)
              ChoiceChip(
                avatar: Icon(context.z.trade(t).icon, size: 18, color: _type == t ? context.z.primaryDark : context.z.trade(t).color),
                label: Text(t),
                selected: _type == t,
                showCheckmark: false,
                labelPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                onSelected: (_) => setState(() => _type = t),
              ),
          ]),
          const SizedBox(height: 22),
          const _Step('2', 'إيه المشكلة؟'),
          AppTextField(controller: _details, label: 'اوصف المشكلة', maxLines: 3),
          const SizedBox(height: 6),
          const _Step('3', 'العنوان'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in _addresses)
              ChoiceChip(avatar: const Icon(Icons.location_on_rounded, size: 18), label: Text(a.label), selected: _addressId == a.id, showCheckmark: false, onSelected: (_) => setState(() => _addressId = a.id)),
            ChoiceChip(avatar: const Icon(Icons.add_location_alt_rounded, size: 18), label: const Text('عنوان تاني'), selected: _addressId == null, showCheckmark: false, onSelected: (_) => setState(() => _addressId = null)),
          ]),
          const SizedBox(height: 12),
          if (_addressId == null)
            AppTextField(controller: _address, label: 'العنوان بالتفاصيل', icon: Icons.location_on_outlined)
          else
            ZCard(child: Row(children: [Icon(Icons.home_rounded, color: context.z.primary), const SizedBox(width: 10), Expanded(child: Text(_addresses.firstWhere((a) => a.id == _addressId).text))])),
          const SizedBox(height: 22),
          const _Step('4', 'الفني يكلمك على أنهي رقم؟'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in _phones)
              ChoiceChip(
                avatar: const Icon(Icons.phone_iphone_rounded, size: 18),
                label: Text(p.label.isEmpty ? p.phone : '${p.label} · ${p.phone}'),
                selected: _phoneId == p.id,
                showCheckmark: false,
                onSelected: (_) => setState(() => _phoneId = p.id),
              ),
            ChoiceChip(avatar: const Icon(Icons.add_rounded, size: 18), label: const Text('رقم تاني'), selected: _phoneId == null, showCheckmark: false, onSelected: (_) => setState(() => _phoneId = null)),
          ]),
          const SizedBox(height: 12),
          if (_phoneId == null) ...[
            AppTextField(controller: _newPhone, label: 'رقم التواصل', keyboardType: TextInputType.phone, icon: Icons.phone_outlined),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _saveNewPhone,
              onChanged: (v) => setState(() => _saveNewPhone = v),
              title: const Text('احفظ الرقم في أرقامي', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: const Text('تقدر تختاره بعد كده في أي طلب', style: TextStyle(fontSize: 12)),
            ),
          ] else
            ZCard(
              child: Row(children: [
                Icon(Icons.phone_iphone_rounded, color: context.z.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(_phones.firstWhere((p) => p.id == _phoneId).phone, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          const SizedBox(height: 18),
          if (_settings != null) _FeeNote(settings: _settings!),
          const SizedBox(height: 18),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: context.z.danger, fontWeight: FontWeight.w700))),
          AppButton(label: 'إرسال الطلب', icon: Icons.send_rounded, loading: _sending, onPressed: _submit),
        ]),
      );
}

class _Step extends StatelessWidget {
  const _Step(this.n, this.title);
  final String n;
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 8),
        child: Row(children: [
          CircleAvatar(radius: 13, backgroundColor: context.z.primary, child: Text(n, style: TextStyle(color: context.z.onPrimary, fontWeight: FontWeight.w800, fontSize: 13))),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        ]),
      );
}

/// The admin note shown to the customer before ordering: the inspection fee and its rule.
class _FeeNote extends StatelessWidget {
  const _FeeNote({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.z.accentSoft, borderRadius: Z.r16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.info_rounded, color: context.z.accent),
            const SizedBox(width: 10),
            Expanded(child: Text(feeLine(settings), style: const TextStyle(fontWeight: FontWeight.w800, height: 1.45))),
          ]),
          const SizedBox(height: 6),
          Text(feePolicyExplain(settings.visitFeeRule), style: const TextStyle(height: 1.55, fontSize: 13)),
          if (settings.visitFeeNote.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(settings.visitFeeNote, style: const TextStyle(height: 1.55, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ]),
      );
}
