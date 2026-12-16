import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import '../../auth/presentation/auth_cubit.dart';

/// The technician profile the customer sees from request details or from favourites.
class TechnicianProfilePage extends StatefulWidget {
  const TechnicianProfilePage({super.key, required this.technicianId});
  final String technicianId;
  @override
  State<TechnicianProfilePage> createState() => _TechnicianProfilePageState();
}

class _TechnicianProfilePageState extends State<TechnicianProfilePage> {
  Technician? _tech;
  bool _loading = true;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await sl<TechnicianRepository>().technician(widget.technicianId);
    final ids = await sl<ProfileRepository>().savedTechnicianIds(sl<AuthCubit>().state.user!.id);
    if (!mounted) return;
    setState(() {
      _tech = t;
      _saved = ids.contains(widget.technicianId);
      _loading = false;
    });
  }

  Future<void> _toggleSaved() async {
    await sl<ProfileRepository>().toggleSavedTechnician(sl<AuthCubit>().state.user!.id, widget.technicianId);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = _tech;
    return Scaffold(
      appBar: AppBar(title: Text(t?.name ?? 'ملف الفني')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : t == null
              ? const EmptyState(icon: Icons.person_off_rounded, title: 'ملف الفني مش متاح')
              : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(gradient: context.z.gradient, borderRadius: Z.r24),
                    child: Column(children: [
                      Container(width: 80, height: 80, decoration: BoxDecoration(color: context.z.avatarBg, shape: BoxShape.circle), child: Icon(context.z.trade(t.serviceType).icon, size: 40, color: context.z.primaryDark)),
                      const SizedBox(height: 12),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(t.name, style: TextStyle(color: context.z.onHeader, fontSize: 22, fontWeight: FontWeight.w800)),
                        if (t.verified) ...[const SizedBox(width: 6), Icon(Icons.verified_rounded, color: context.z.onHeader, size: 20)],
                      ]),
                      const SizedBox(height: 4),
                      Text('${t.serviceType} · ${t.area}', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xE6FFFFFF))),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                        _HeadStat(t.rating.toStringAsFixed(1), 'التقييم'),
                        _HeadStat('${t.completedJobs}', 'شغلانة خلصها'),
                        _HeadStat('${t.experienceYears}', 'سنة خبرة'),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _toggleSaved,
                        style: OutlinedButton.styleFrom(foregroundColor: _saved ? context.z.danger : context.z.primary, side: BorderSide(color: (_saved ? context.z.danger : context.z.primary).withValues(alpha: .5)), padding: const EdgeInsets.symmetric(vertical: 13)),
                        icon: Icon(_saved ? Icons.favorite_rounded : Icons.favorite_border_rounded),
                        label: Text(_saved ? 'في مفضّليك' : 'احفظه في المفضّلين', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: t.phone));
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتنسخ رقم الفني')));
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: context.z.primary, side: BorderSide(color: context.z.primary.withValues(alpha: .5)), padding: const EdgeInsets.symmetric(vertical: 13)),
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('انسخ الرقم', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ]),
                  if (t.bio.isNotEmpty) ...[
                    const SectionHeader('نبذة'),
                    ZCard(child: Text(t.bio, style: const TextStyle(height: 1.6))),
                  ],
                  const SectionHeader('التقييمات'),
                  if (t.reviews.isEmpty)
                    ZCard(child: Text('لسه مفيش تقييمات مكتوبة.', style: TextStyle(color: context.z.inkSoft)))
                  else
                    for (final rev in t.reviews)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ZCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [StarRow(rev.rating.toDouble(), size: 18), const Spacer(), Text(ago(rev.createdAt), style: TextStyle(color: context.z.inkSoft, fontSize: 12.5))]),
                            if (rev.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(rev.note, style: const TextStyle(height: 1.5))),
                            const SizedBox(height: 4),
                            Text(rev.customerName, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
                          ]),
                        ),
                      ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r16),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.info_rounded, color: context.z.primaryDark, size: 20),
                      SizedBox(width: 10),
                      Expanded(child: Text('الإدارة هي اللي بتعيّن الفني المناسب لكل طلب. تقدر تطلب خدمة وتذكر إنك تحب تتعامل مع الفني ده.', style: TextStyle(height: 1.55, fontSize: 13))),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  AppButton(label: 'اطلب خدمة', icon: Icons.add_rounded, onPressed: () => context.push('/customer/new?service=${Uri.encodeComponent(t.serviceType)}')),
                ]),
    );
  }
}

class _HeadStat extends StatelessWidget {
  const _HeadStat(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: TextStyle(color: context.z.onHeader, fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
      ]);
}
