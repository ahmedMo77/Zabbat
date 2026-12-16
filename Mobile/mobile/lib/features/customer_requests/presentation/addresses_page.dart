import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../auth/presentation/auth_cubit.dart';

class AddressesPage extends StatefulWidget {
  const AddressesPage({super.key});
  @override
  State<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends State<AddressesPage> {
  List<UserAddress>? _list;
  String get _uid => sl<AuthCubit>().state.user!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await sl<ProfileRepository>().addresses(_uid);
    if (mounted) setState(() => _list = l);
  }

  Future<void> _add() async {
    final label = TextEditingController();
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عنوان جديد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          AppTextField(controller: label, label: 'الاسم (البيت، الشغل...)'),
          AppTextField(controller: text, label: 'العنوان بالتفاصيل', maxLines: 2),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
      ),
    );
    if (ok == true && label.text.trim().isNotEmpty && text.text.trim().isNotEmpty) {
      await sl<ProfileRepository>().addAddress(_uid, label.text.trim(), text.text.trim());
      await _load();
    }
    label.dispose();
    text.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: const Text('عناويني')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _add, backgroundColor: context.z.primary, foregroundColor: context.z.onPrimary, icon: const Icon(Icons.add_location_alt_rounded), label: const Text('عنوان جديد')),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
              ? const EmptyState(icon: Icons.location_off_rounded, title: 'مفيش عناوين', subtitle: 'ضيف عنوانك عشان تختاره بسرعة في الطلبات.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => ZCard(
                    child: Row(children: [
                      Container(width: 44, height: 44, decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r12), child: Icon(Icons.location_on_rounded, color: context.z.primary)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(list[i].label, style: const TextStyle(fontWeight: FontWeight.w800)), Text(list[i].text, style: TextStyle(color: context.z.inkSoft))])),
                      IconButton(
                        onPressed: () async {
                          await sl<ProfileRepository>().removeAddress(_uid, list[i].id);
                          await _load();
                        },
                        icon: Icon(Icons.delete_outline_rounded, color: context.z.danger),
                      ),
                    ]),
                  ),
                ),
    );
  }
}
