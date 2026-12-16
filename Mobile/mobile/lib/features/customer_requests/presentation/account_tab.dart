import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../app/theme_controller.dart';
import '../../../core/status_labels.dart';
import '../../auth/presentation/auth_cubit.dart';
import 'requests_cubit.dart';

class AccountTab extends StatelessWidget {
  const AccountTab({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) => BlocBuilder<RequestsCubit, RequestsState>(
        builder: (context, state) {
          final done = completedCount(state.items);
          return ListView(padding: EdgeInsets.zero, children: [
            GradientHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Row(children: [
                CircleAvatar(radius: 34, backgroundColor: context.z.avatarBg, child: Text(user.name.characters.first, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: context.z.primaryDark))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(user.name, style: TextStyle(color: context.z.onHeader, fontSize: 22, fontWeight: FontWeight.w800)),
                    Text(user.email, textDirection: TextDirection.ltr, style: const TextStyle(color: Color(0xE6FFFFFF))),
                    if (user.phone.isNotEmpty) Text(user.phone, textDirection: TextDirection.ltr, style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 13)),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(children: [
                Row(children: [
                  Expanded(child: _Stat('${state.items.length}', 'طلب')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat('$done', 'مكتمل')),
                ]),
                const SizedBox(height: 16),
                _Item(Icons.person_rounded, 'بياناتي', 'الاسم والعنوان، وتغيير الإيميل', () => context.push('/customer/profile')),
                _Item(Icons.phone_iphone_rounded, 'أرقام التواصل', 'أرقامك والرقم الافتراضي اللي الفني بيكلمك عليه', () => context.push('/customer/phones')),
                _Item(Icons.location_on_rounded, 'عناويني', 'البيت والشغل وأي مكان تاني', () => context.push('/customer/addresses')),
                _Item(Icons.favorite_rounded, 'فنييني المفضلين', 'اللي عجبك شغلهم', () => context.push('/customer/saved')),
                _Item(Icons.info_outline_rounded, 'عن سعر الزيارة', 'السعر بتحدده الإدارة، وبيتضاف أو بيتخصم أو بيتلغي حسب قاعدة الإدارة لو وافقت على التصليح', () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('سعر الزيارة والفحص'),
                      content: const Text('سعر الزيارة بتحدده الإدارة وبيظهر في كل طلب وقت إنشائه. لو وافقت على التصليح، الإدارة بتحدد لو سعر الزيارة بيتضاف على سعر التصليح أو بيتخصم منه أو بيتلغي. ولو رفضت التصليح بتدفع سعر الزيارة بس.', style: TextStyle(height: 1.6)),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: sl<ThemeController>(),
                  builder: (context, _) => ThemeSwitchTile(
                    dark: sl<ThemeController>().isDark,
                    onChanged: (v) => sl<ThemeController>().setDark(v),
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(label: 'تسجيل خروج', outlined: true, icon: Icons.logout_rounded, onPressed: () => sl<AuthCubit>().logout()),
              ]),
            ),
          ]);
        },
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => ZCard(
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: context.z.primary)),
          Text(label, style: TextStyle(color: context.z.inkSoft)),
        ]),
      );
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.title, this.sub, this.onTap);
  final IconData icon;
  final String title;
  final String sub;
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
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
              ]),
            ),
            Icon(Icons.chevron_left_rounded, color: context.z.inkSoft),
          ]),
        ),
      );
}
