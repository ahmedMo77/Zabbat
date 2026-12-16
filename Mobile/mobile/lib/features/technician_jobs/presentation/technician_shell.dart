import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../app/theme_controller.dart';
import '../../../core/format.dart';
import '../../../core/status_labels.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../customer_requests/presentation/request_card.dart';
import '../../customer_requests/presentation/requests_cubit.dart';

/// Technician UI: today, my schedule, my work summary, my ratings, my account.
class TechnicianShell extends StatefulWidget {
  const TechnicianShell({super.key});
  @override
  State<TechnicianShell> createState() => _TechnicianShellState();
}

class _TechnicianShellState extends State<TechnicianShell> {
  int _tab = 0;
  bool _available = true;

  /// Ratings come from GET /api/technician/summary, which counts every rated job. The request
  /// list only holds this technician's jobs, so an average computed from it drifts.
  TechnicianRatings _ratings = const TechnicianRatings.empty();
  bool _ratingsLoading = true;
  String? _ratingsError;

  @override
  void initState() {
    super.initState();
    sl<ProfileRepository>().isAvailable(sl<AuthCubit>().state.user!.id).then((
      v,
    ) {
      if (mounted) setState(() => _available = v);
    });
    _loadRatings();
  }

  Future<void> _loadRatings() async {
    setState(() => _ratingsLoading = true);
    final r = await sl<TechnicianRepository>().myRatings();
    if (!mounted) return;
    r.when(
      ok: (v) => setState(() {
        _ratings = v;
        _ratingsLoading = false;
        _ratingsError = null;
      }),
      err: (f) => setState(() {
        _ratingsLoading = false;
        _ratingsError = f.message;
      }),
    );
  }

  Future<void> _setAvailable(bool v) async {
    setState(() => _available = v);
    await sl<ProfileRepository>().setAvailable(
      sl<AuthCubit>().state.user!.id,
      v,
    );
  }

  @override
  Widget build(BuildContext context) {
    // After signing out the state is cleared before the router redirects to login.
    final user = sl<AuthCubit>().state.user;
    if (user == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return BlocProvider(
      create: (_) => RequestsCubit(sl(), user)..load(),
      child: RequestsErrorListener(
        child: Builder(
          builder: (context) => Scaffold(
            body: IndexedStack(
              index: _tab,
              children: [
                _TodayTab(
                  user: user,
                  available: _available,
                  onAvailable: _setAvailable,
                  ratings: _ratings,
                ),
                const _ScheduleTab(),
                _WorkSummaryTab(ratings: _ratings),
                _RatingsTab(
                  ratings: _ratings,
                  loading: _ratingsLoading,
                  error: _ratingsError,
                  onRetry: _loadRatings,
                ),
                _ProfileTab(
                  user: user,
                  available: _available,
                  onAvailable: _setAvailable,
                ),
              ],
            ),
            // The system bar (Android buttons) sat on top of the navigation bar and clipped the first tab,
            // so we reserve the viewPadding space below and shorten the labels so all five fit comfortably.
            bottomNavigationBar: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom,
              ),
              color: Theme.of(context).colorScheme.surface,
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  height: 62,
                  labelTextStyle: WidgetStateProperty.all(
                    const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ),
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
                      label: 'اليوم',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month_rounded),
                      label: 'جدولي',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.insights_outlined),
                      selectedIcon: Icon(Icons.insights_rounded),
                      label: 'ملخص',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.star_outline_rounded),
                      selectedIcon: Icon(Icons.star_rounded),
                      label: 'تقييمات',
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
      ),
    );
  }
}

Future<void> _openJob(BuildContext context, String id) async {
  await context.push('/technician/job/$id');
  if (context.mounted) context.read<RequestsCubit>().load();
}


class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.available, required this.onChanged});
  final bool available;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(color: context.z.surface, borderRadius: Z.r16),
    child: Row(
      children: [
        Icon(
          available ? Icons.bolt_rounded : Icons.bedtime_outlined,
          color: available ? context.z.primary : context.z.inkSoft,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                available ? 'متاح لاستلام شغل' : 'مش متاح دلوقتي',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                available
                    ? 'الإدارة ممكن تعيّنلك طلبات جديدة'
                    : 'الإدارة مش هتعيّنلك طلبات جديدة',
                style: TextStyle(color: context.z.inkSoft, fontSize: 12.5),
              ),
            ],
          ),
        ),
        Switch(value: available, onChanged: onChanged),
      ],
    ),
  );
}

class _TodayTab extends StatelessWidget {
  const _TodayTab({
    required this.user,
    required this.available,
    required this.onAvailable,
    required this.ratings,
  });
  final TechnicianRatings ratings;
  final AppUser user;
  final bool available;
  final ValueChanged<bool> onAvailable;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<RequestsCubit, RequestsState>(
    builder: (context, state) {
      final now = DateTime.now();
      final active = state.items.where((r) => isWorkable(r.status)).toList()
        ..sort(
          (a, b) => (a.expectedArrival ?? a.createdAt).compareTo(
            b.expectedArrival ?? b.createdAt,
          ),
        );
      // The same list جدولي shows, so a job cannot be on one screen and missing from the other.
      final openJobs = scheduledJobs(state.items).length;
      final doneToday = state.items
          .where((r) => isCompleted(r.status) && sameDay(completedAtOf(r), now))
          .length;
      final next = active.firstOrNull;
      final held = state.items
          .where(
            (r) =>
                r.status == RequestStatus.priceDisputed ||
                r.status == RequestStatus.awaitingConfirmation,
          )
          .toList();
      final first = user.name.split(' ').first;
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                const SizedBox(height: 20),
                Text(
                  '${greeting()} يا $first',
                  style: TextStyle(
                    color: context.z.onHeader,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  openJobsLine(openJobs),
                  style: const TextStyle(
                    color: Color(0xE6FFFFFF),
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 16),
                _AvailabilityCard(available: available, onChanged: onAvailable),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        Icons.work_rounded,
                        '$openJobs',
                        'شغل مفتوح',
                        context.z.info,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Stat(
                        Icons.check_circle_rounded,
                        '$doneToday',
                        'خلصت النهارده',
                        context.z.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Stat(
                        Icons.star_rounded,
                        ratings.hasRatings
                            ? ratings.average.toStringAsFixed(1)
                            : '-',
                        'تقييمي',
                        context.z.accent,
                      ),
                    ),
                  ],
                ),
                if (next != null) ...[
                  const SectionHeader('الشغلانة الجاية'),
                  _NextJob(
                    request: next,
                    onTap: () => _openJob(context, next.id),
                  ),
                ],
                if (active.length > 1)
                  SectionHeader('باقي شغلي (${active.length - 1})'),
                if (state.loading && state.items.isEmpty)
                  const Center(child: CircularProgressIndicator()),
                if (state.error != null &&
                    state.items.isEmpty &&
                    !state.loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: ErrorState(
                      message: state.error!,
                      onRetry: () => context.read<RequestsCubit>().load(),
                    ),
                  ),
                if (active.isEmpty && !state.loading && state.error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: EmptyState(
                      icon: Icons.event_available_rounded,
                      title: 'مفيش طلبات معيّنة ليك',
                      subtitle: 'أول ما الإدارة تعيّنلك طلب هيظهر هنا.',
                    ),
                  ),
                for (final r in active.skip(1))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RequestCard(
                      request: r,
                      showCustomer: true,
                      onTap: () => _openJob(context, r.id),
                    ),
                  ),
                if (held.isNotEmpty) ...[
                  const SectionHeader('مستني فلوس أو مراجعة'),
                  for (final r in held)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: RequestCard(
                        request: r,
                        showCustomer: true,
                        onTap: () => _openJob(context, r.id),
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

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.value, this.label, this.color);
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => ZCard(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    child: Column(
      children: [
        Icon(icon, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        Text(label, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
      ],
    ),
  );
}

class _NextJob extends StatelessWidget {
  const _NextJob({required this.request, required this.onTap});
  final ServiceRequest request;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final r = request;
    return Material(
      color: context.z.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Z.r24,
        side: BorderSide(
          color: context.z.accent.withValues(alpha: .6),
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: Z.r24,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TradeBadge(r.serviceType),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.serviceType,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                          ),
                        ),
                        Text(
                          r.details,
                          style: TextStyle(color: context.z.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(r.status),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    color: context.z.inkSoft,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.customerName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (r.expectedArrival != null) ...[
                    Icon(
                      Icons.schedule_rounded,
                      color: context.z.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${dayLabel(r.expectedArrival!)} ${timeOf(r.expectedArrival!)}',
                      style: TextStyle(
                        color: context.z.accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: context.z.inkSoft,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.address,
                      style: TextStyle(color: context.z.inkSoft),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleTab extends StatelessWidget {
  const _ScheduleTab();

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, state) {
        // The rule is the whole rule: a job that is still open appears here. No date grouping, no
        // dependence on an arrival time, and a job in a dispute or waiting on the customer stays
        // on the list because it is still on his plate.
        final jobs = scheduledJobs(state.items);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text(
                'جدولي',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: (state.error != null && state.items.isEmpty)
                  ? ErrorState(
                      message: state.error!,
                      onRetry: () => context.read<RequestsCubit>().load(),
                    )
                  : jobs.isEmpty
                  ? const EmptyState(
                      icon: Icons.calendar_month_rounded,
                      title: 'مفيش شغل مفتوح عندك',
                      subtitle: 'الشغل اللي الإدارة بتعيّنه لك بيفضل هنا لحد ما يتقفل.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final r in jobs)
                          Padding(padding: const EdgeInsets.only(bottom: 10), child: _scheduleCard(context, r)),
                      ],
                    ),
            ),
          ],
        );
      },
    ),
  );

  Widget _scheduleCard(BuildContext context, ServiceRequest r) {
    final at = r.expectedArrival;
    return ZCard(
      onTap: () => _openJob(context, r.id),
      child: Row(
        children: [
          if (at != null) ...[
            Container(
              width: 70,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r12),
              child: Text(
                timeOf(at),
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w800, color: context.z.primaryDark),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.serviceType} · ${r.customerName}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                // What he is going to fix, then where.
                Text(r.details, style: const TextStyle(fontSize: 13.5, height: 1.35)),
                Text(r.address, style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
                const SizedBox(height: 4),
                StatusPill(r.status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// My work summary: job count, visits closed after inspection, and the amounts collected.
/// No "profit" and no net income here, because the platform share is still being decided by the admin.
class _WorkSummaryTab extends StatelessWidget {
  const _WorkSummaryTab({required this.ratings});
  final TechnicianRatings ratings;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, state) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final days = [
          for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
        ];
        final done = state.items.where((r) => isCompleted(r.status)).toList();
        final visits = state.items
            .where((r) => r.status == RequestStatus.declinedRepair)
            .toList();
        bool week(ServiceRequest r) => !completedAtOf(r).isBefore(days.first);
        final weekDone = done.where(week).length;
        final weekVisits = visits.where(week).length;
        final perDay = [
          for (final d in days)
            done.where((r) => sameDay(completedAtOf(r), d)).length,
        ];
        final maxV = perDay.fold<int>(1, (m, v) => v > m ? v : m);
        final collectedAll = state.items.fold<num>(
          0,
          (s, r) => s + r.collected,
        );
        final collectedWeek = state.items
            .where(week)
            .fold<num>(0, (s, r) => s + r.collected);
        final recent = state.items.where((r) => r.collected > 0).toList()
          ..sort((a, b) => completedAtOf(b).compareTo(completedAtOf(a)));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(
                'ملخص أعمالي',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: context.z.gradient,
                borderRadius: Z.r24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'آخر 7 أيام',
                    style: TextStyle(color: Color(0xE6FFFFFF)),
                  ),
                  Text(
                    '$weekDone',
                    style: TextStyle(
                      color: context.z.onHeader,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    weekDone == 0
                        ? 'لسه مخلصتش شغل الأسبوع ده'
                        : weekDone == 1
                        ? 'شغلانة خلصتها'
                        : weekDone == 2
                        ? 'شغلانتين خلصتهم'
                        : 'شغلانات خلصتها',
                    style: TextStyle(
                      color: context.z.onHeader,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    weekVisits == 0
                        ? 'ومفيش زيارات اتقفلت بعد الفحص'
                        : weekVisits == 1
                        ? 'وزيارة واحدة اتقفلت بعد الفحص'
                        : weekVisits == 2
                        ? 'وزيارتين اتقفلوا بعد الفحص'
                        : 'و$weekVisits زيارات اتقفلت بعد الفحص',
                    style: const TextStyle(
                      color: Color(0xCCFFFFFF),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeader('الأرقام'),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    Icons.task_alt_rounded,
                    '${done.length}',
                    'شغل مكتمل',
                    context.z.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    Icons.star_rounded,
                    ratings.hasRatings
                        ? ratings.average.toStringAsFixed(1)
                        : '-',
                    'متوسط تقييمي',
                    context.z.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    Icons.do_not_disturb_on_rounded,
                    '${visits.length}',
                    'زيارة بعد الفحص',
                    context.z.inkSoft,
                  ),
                ),
              ],
            ),
            const SectionHeader('المبالغ المحصّلة'),
            ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        color: context.z.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'محصّل من العملاء',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        egp(collectedAll),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: context.z.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'منهم ${egp(collectedWeek)} في آخر 7 أيام',
                    style: TextStyle(color: context.z.inkSoft, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.z.accentSoft,
                      borderRadius: Z.r12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_rounded,
                          size: 18,
                          color: context.z.ink,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ده تسجيل للمبالغ اللي حصّلتها من العملاء في شغلك.',
                            style: TextStyle(height: 1.5, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeader('شغلي يوم بيوم'),
            ZCard(
              child: SizedBox(
                height: 164,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < days.length; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (perDay[i] > 0)
                              Text(
                                '${perDay[i]}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.z.inkSoft,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Container(
                              height: 6 + 84 * (perDay[i] / maxV),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: sameDay(days[i], today)
                                    ? context.z.accent
                                    : context.z.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dayName(days[i]).replaceFirst('ال', ''),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.z.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SectionHeader('آخر الأعمال'),
            if (recent.isEmpty)
              const EmptyState(
                icon: Icons.work_history_rounded,
                title: 'لسه مفيش شغل متسجل',
              ),
            for (final r in recent.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZCard(
                  onTap: () => _openJob(context, r.id),
                  child: Row(
                    children: [
                      TradeBadge(r.serviceType, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r.serviceType} · ${r.customerName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${dayLabel(r.createdAt)}${r.status == RequestStatus.declinedRepair ? ' · زيارة فقط' : ''}',
                              style: TextStyle(
                                color: context.z.inkSoft,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        egp(r.collected),
                        style: TextStyle(
                          color: context.z.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _RatingsTab extends StatelessWidget {
  const _RatingsTab({
    required this.ratings,
    required this.loading,
    required this.error,
    required this.onRetry,
  });
  final TechnicianRatings ratings;
  final bool loading;
  final String? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(
            'تقييماتي',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
        ),
        if (loading && !ratings.hasRatings)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null && !ratings.hasRatings)
          ZCard(
            child: Column(
              children: [
                Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.6, color: context.z.inkSoft),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'جرّب تاني',
                  outlined: true,
                  onPressed: () => onRetry(),
                ),
              ],
            ),
          )
        else if (!ratings.hasRatings)
          const EmptyState(
            icon: Icons.star_outline_rounded,
            title: 'لسه مفيش تقييمات',
            subtitle: 'تقييمات العملاء بتظهر هنا بعد ما يخلصوا الطلب.',
          )
        else ...[
          ZCard(
            child: Column(
              children: [
                Text(
                  ratings.average.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800),
                ),
                StarRow(ratings.average, size: 22),
                const SizedBox(height: 6),
                Text(
                  ratingsCountLabel(ratings.count),
                  style: TextStyle(color: context.z.inkSoft),
                ),
              ],
            ),
          ),
          if (ratings.recent.isNotEmpty) ...[
            const SectionHeader('آراء العملاء'),
            for (final r in ratings.recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StarRow(r.stars.toDouble(), size: 19),
                          const Spacer(),
                          Text(
                            dayLabel(r.createdAt),
                            style: TextStyle(
                              color: context.z.inkSoft,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        r.comment == null || r.comment!.isEmpty
                            ? 'من غير ملاحظات'
                            : r.comment!,
                        style: TextStyle(
                          height: 1.5,
                          color: r.comment == null || r.comment!.isEmpty
                              ? context.z.inkSoft
                              : context.z.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        r.requestNumber.isEmpty
                            ? r.customerName
                            : '${r.customerName} · ${r.requestNumber}',
                        style: TextStyle(
                          color: context.z.inkSoft,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ],
    ),
  );
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.user,
    required this.available,
    required this.onAvailable,
  });
  final AppUser user;
  final bool available;
  final ValueChanged<bool> onAvailable;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RequestsCubit, RequestsState>(
        builder: (context, state) => ListView(
          padding: EdgeInsets.zero,
          children: [
            GradientHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: context.z.avatarBg,
                    child: Text(
                      user.name.characters.first,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: context.z.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: TextStyle(
                            color: context.z.onHeader,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          user.phone,
                          style: const TextStyle(color: Color(0xE6FFFFFF)),
                        ),
                        Text(
                          user.email,
                          style: const TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AvailabilityCard(
                    available: available,
                    onChanged: onAvailable,
                  ),
                  const SizedBox(height: 14),
                  ListenableBuilder(
                    listenable: sl<ThemeController>(),
                    builder: (context, _) => ThemeSwitchTile(
                      dark: sl<ThemeController>().isDark,
                      onChanged: (v) => sl<ThemeController>().setDark(v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ZCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          color: context.z.primary,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'حسابك بتديره الإدارة. لو عايز تغيّر بياناتك كلّم الإدارة، والباسورد تقدر تغيّره من هنا.',
                            style: TextStyle(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'تغيير الباسورد',
                    outlined: true,
                    icon: Icons.lock_reset_rounded,
                    onPressed: () => context.push('/change-password'),
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    label: 'تسجيل خروج',
                    outlined: true,
                    icon: Icons.logout_rounded,
                    onPressed: () => sl<AuthCubit>().logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
