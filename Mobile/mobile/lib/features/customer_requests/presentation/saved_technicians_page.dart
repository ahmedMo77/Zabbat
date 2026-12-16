import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../auth/presentation/auth_cubit.dart';

/// The technicians the customer saved as favourites (from request details or the technician profile).
class SavedTechniciansPage extends StatefulWidget {
  const SavedTechniciansPage({super.key});
  @override
  State<SavedTechniciansPage> createState() => _SavedTechniciansPageState();
}

class _SavedTechniciansPageState extends State<SavedTechniciansPage> {
  List<Technician>? _list;
  AppUser get _user => sl<AuthCubit>().state.user!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ids = await sl<ProfileRepository>().savedTechnicianIds(_user.id);
    final techs = await sl<TechnicianRepository>().techniciansByIds(ids);
    if (mounted) setState(() => _list = techs);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: const Text('فنييني المفضلين')),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
              ? const EmptyState(icon: Icons.favorite_border_rounded, title: 'لسه مفيش مفضلين', subtitle: 'من تفاصيل أي طلب اضغط القلب جنب اسم الفني عشان تحفظه هنا.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = list[i];
                    return ZCard(
                      onTap: () async {
                        await context.push('/customer/technician/${t.id}');
                        if (mounted) await _load();
                      },
                      child: Row(children: [
                        TradeBadge(t.serviceType),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Flexible(child: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                              if (t.verified) ...[const SizedBox(width: 4), Icon(Icons.verified_rounded, size: 16, color: context.z.primary)],
                            ]),
                            Text('${t.serviceType} · ${t.area}', style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
                            Padding(padding: const EdgeInsets.only(top: 4), child: Row(children: [StarRow(t.rating, size: 15), const SizedBox(width: 6), Text('${t.rating.toStringAsFixed(1)} · ${t.completedJobs} شغلانة', style: TextStyle(color: context.z.inkSoft, fontSize: 12.5))])),
                          ]),
                        ),
                        IconButton(
                          onPressed: () async {
                            await sl<ProfileRepository>().toggleSavedTechnician(_user.id, t.id);
                            await _load();
                          },
                          icon: Icon(Icons.favorite_rounded, color: context.z.danger),
                        ),
                      ]),
                    );
                  },
                ),
    );
  }
}
