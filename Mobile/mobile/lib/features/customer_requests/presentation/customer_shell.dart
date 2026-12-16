import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/format.dart';
import '../../../core/status_labels.dart';
import '../../auth/presentation/auth_cubit.dart';
import 'account_tab.dart';
import 'notifications_tab.dart';
import 'request_card.dart';
import 'requests_cubit.dart';

/// Customer UI: 4 tabs (home, my requests, notifications, account).
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _tab = 0;

  @override
  @override
  Widget build(BuildContext context) => BlocProvider<AuthCubit>.value(
    value: sl<AuthCubit>(),
    child: BlocBuilder<AuthCubit, AuthState>(
      builder: (context, auth) {
        // After signing out the state is cleared before the router redirects to login.
        final user = auth.user ?? sl<AuthCubit>().state.user;
        if (user == null)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        return BlocProvider(
          create: (_) => RequestsCubit(sl(), user)..load(),
          child: RequestsErrorListener(
            child: Builder(
              builder: (context) => Scaffold(
                body: IndexedStack(
                  index: _tab,
                  children: [
                    _HomeTab(
                      user: user,
                      goOrders: () => setState(() => _tab = 1),
                    ),
                    const _OrdersTab(),
                    const NotificationsTab(),
                    AccountTab(user: user),
                  ],
                ),
                // Same story as the system bar: we reserve its space below the bar.
                bottomNavigationBar: Container(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  color: Theme.of(context).colorScheme.surface,
                  child: NavigationBar(
                    selectedIndex: _tab,
                    onDestinationSelected: (i) {
                      setState(() => _tab = i);
                      context.read<RequestsCubit>().load();
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: 'الرئيسية',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long_rounded),
                        label: 'طلباتي',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.notifications_none_rounded),
                        selectedIcon: Icon(Icons.notifications_rounded),
                        label: 'إشعارات',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline_rounded),
                        selectedIcon: Icon(Icons.person_rounded),
                        label: 'حسابي',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.user, required this.goOrders});
  final AppUser user;
  final VoidCallback goOrders;
  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  List<String> _services = const [];

  @override
  void initState() {
    super.initState();
    sl<RequestRepository>().activeServices().then((r) {
      if (mounted)
        setState(() => r.when(ok: (l) => _services = l, err: (_) {}));
    });
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) context.read<RequestsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.user.name.split(' ').first;
    return BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, state) {
        final active = state.items.where((r) => isActive(r.status)).toList();
        final recent = state.items.take(3).toList();
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            GradientHeader(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 40, onDark: true),
                      const SizedBox(width: 10),
                      const BrandWord(height: 20, onDark: true),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'أهلاً يا $first',
                    style: TextStyle(
                      color: context.z.onHeader,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'عايز تظبّط إيه النهارده؟',
                    style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 17),
                  ),
                  const SizedBox(height: 18),
                  Material(
                    color: context.z.surface,
                    borderRadius: Z.r16,
                    child: InkWell(
                      borderRadius: Z.r16,
                      onTap: () => _open('/customer/new'),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.add_circle_rounded,
                              color: context.z.primary,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'اوصف مشكلتك واطلب فني',
                                style: TextStyle(
                                  color: context.z.inkSoft,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_back_rounded,
                              color: context.z.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (active.isNotEmpty) ...[
                    const SectionHeader('طلبك الجاري'),
                    _ActiveBanner(
                      request: active.first,
                      onTap: () =>
                          _open('/customer/request/${active.first.id}'),
                    ),
                  ],
                  const SectionHeader('الخدمات'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: .82,
                    children: [
                      for (final s in _services)
                        _TradeTile(
                          name: s,
                          onTap: () => _open(
                            '/customer/new?service=${Uri.encodeComponent(s)}',
                          ),
                        ),
                    ],
                  ),
                  const SectionHeader('ليه إحنا؟'),
                  const _Perk(
                    Icons.verified_user_rounded,
                    'فنيين معتمدين',
                    'الإدارة بتختار الفني المناسب ليك',
                  ),
                  const _Perk(
                    Icons.payments_rounded,
                    'سعر واضح',
                    'سعر الزيارة معروف من الأول',
                  ),
                  const _Perk(
                    Icons.price_check_rounded,
                    'موافقتك الأول',
                    'بتوافق على السعر النهائي قبل الإنهاء',
                  ),
                  if (recent.isNotEmpty) ...[
                    SectionHeader(
                      'آخر طلباتك',
                      action: 'عرض الكل',
                      onAction: widget.goOrders,
                    ),
                    for (final r in recent)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RequestCard(
                          request: r,
                          onTap: () => _open('/customer/request/${r.id}'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActiveBanner extends StatelessWidget {
  const _ActiveBanner({required this.request, required this.onTap});
  final ServiceRequest request;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final r = request;
    final st = statusStyle(context, r.status);
    return ZCard(
      onTap: onTap,
      border: st.color.withValues(alpha: .4),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: st.color.withValues(alpha: .14),
              shape: BoxShape.circle,
            ),
            child: Icon(st.icon, color: st.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.serviceType} · ${statusLabel(r.status)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (r.expectedArrival != null &&
                    r.status == RequestStatus.assigned)
                  Text(
                    'الوصول المتوقع ${dayLabel(r.expectedArrival!)} ${timeOf(r.expectedArrival!)}',
                    style: TextStyle(color: context.z.inkSoft),
                  )
                else if (r.technicianName != null)
                  Text(
                    'الفني: ${r.technicianName}',
                    style: TextStyle(color: context.z.inkSoft),
                  )
                else
                  Text(
                    'الإدارة بتختارلك الفني المناسب',
                    style: TextStyle(color: context.z.inkSoft),
                  ),
              ],
            ),
          ),
          Text(
            'تابع',
            style: TextStyle(
              color: context.z.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          Icon(Icons.chevron_left_rounded, color: context.z.primary),
        ],
      ),
    );
  }
}

class _TradeTile extends StatelessWidget {
  const _TradeTile({required this.name, required this.onTap});
  final String name;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: context.z.surface,
    borderRadius: Z.r16,
    child: InkWell(
      borderRadius: Z.r16,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TradeBadge(name, size: 52),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ],
      ),
    ),
  );
}

class _Perk extends StatelessWidget {
  const _Perk(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.z.primarySoft,
      borderRadius: Z.r16,
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.z.surface,
            borderRadius: Z.r12,
          ),
          child: Icon(icon, color: context.z.primaryDark, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: context.z.primaryDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: TextStyle(
                  color: context.z.inkSoft,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OrdersTab extends StatefulWidget {
  const _OrdersTab();
  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  bool _current = true;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, state) {
        final list = state.items
            .where((r) => isActive(r.status) == _current)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                'طلباتي',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('الجارية')),
                  ButtonSegment(value: false, label: Text('السابقة')),
                ],
                selected: {_current},
                onSelectionChanged: (s) => setState(() => _current = s.first),
              ),
            ),
            Expanded(
              child: state.loading && state.items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : (state.error != null && state.items.isEmpty)
                  ? ErrorState(
                      message: state.error!,
                      onRetry: () => context.read<RequestsCubit>().load(),
                    )
                  : list.isEmpty
                  ? EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: _current ? 'مفيش طلبات جارية' : 'مفيش طلبات سابقة',
                      subtitle: 'اطلب أول خدمة وهتتابعها من هنا.',
                      action: _current
                          ? AppButton(
                              label: 'اطلب خدمة',
                              icon: Icons.add_rounded,
                              onPressed: () => context.push('/customer/new'),
                            )
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => RequestCard(
                        request: list[i],
                        onTap: () async {
                          await context.push('/customer/request/${list[i].id}');
                          if (context.mounted)
                            context.read<RequestsCubit>().load();
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    ),
  );
}
