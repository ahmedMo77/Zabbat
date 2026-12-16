import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

String statusLabel(RequestStatus s) => switch (s) {
      RequestStatus.pending => 'في انتظار الإدارة',
      RequestStatus.assigned => 'تم تعيين فني',
      RequestStatus.onTheWay => 'الفني في الطريق',
      RequestStatus.arrived => 'الفني وصل',
      RequestStatus.inProgress => 'جاري التصليح',
      RequestStatus.quoted => 'سعر التصليح اتسجل',
      RequestStatus.awaitingConfirmation => 'مستني تأكيدك للمبلغ',
      RequestStatus.finished => 'تم الانتهاء',
      RequestStatus.declinedRepair => 'اتقفل بعد الفحص (زيارة فقط)',
      RequestStatus.quoteRefused => 'اتقفل · زيارة فقط',
      RequestStatus.priceDisputed => 'اعترض على المبلغ · مراجعة الإدارة',
      RequestStatus.closed => 'تم الانتهاء',
      RequestStatus.resolvedByAdmin => 'اتحسم من الإدارة',
      RequestStatus.cancelled => 'ملغي',
    };

({Color color, IconData icon}) statusStyle(BuildContext context, RequestStatus s) {
  final z = context.z;
  return switch (s) {
      RequestStatus.pending => (color: z.accent, icon: Icons.hourglass_top_rounded),
      RequestStatus.assigned => (color: z.info, icon: Icons.person_pin_circle_rounded),
      RequestStatus.onTheWay => (color: z.info, icon: Icons.directions_car_rounded),
      RequestStatus.arrived => (color: z.info, icon: Icons.place_rounded),
      RequestStatus.inProgress => (color: z.accent, icon: Icons.build_rounded),
      RequestStatus.quoted => (color: z.accent, icon: Icons.request_quote_rounded),
      RequestStatus.awaitingConfirmation => (color: z.primary, icon: Icons.fact_check_rounded),
      RequestStatus.finished => (color: z.primary, icon: Icons.check_circle_rounded),
      RequestStatus.declinedRepair => (color: z.inkSoft, icon: Icons.do_not_disturb_on_rounded),
      RequestStatus.quoteRefused => (color: z.inkSoft, icon: Icons.do_not_disturb_on_rounded),
      RequestStatus.priceDisputed => (color: z.accent, icon: Icons.gavel_rounded),
      RequestStatus.closed => (color: z.primary, icon: Icons.check_circle_rounded),
      RequestStatus.resolvedByAdmin => (color: z.primary, icon: Icons.verified_rounded),
      RequestStatus.cancelled => (color: z.inkSoft, icon: Icons.cancel_rounded),
    };
}

/// The request finished its work. The server can call that ending Closed, the legacy Completed
/// (which the app maps to closed when it reads the row), or ResolvedByAdmin after a dispute. Every
/// screen that counts completed work uses this one predicate, so a request counts whichever name
/// the API used and whichever version of the app closed it.
bool isCompleted(RequestStatus s) =>
    s == RequestStatus.closed ||
    s == RequestStatus.finished ||
    s == RequestStatus.resolvedByAdmin;

/// When the work ended. Older rows carry no closedAt, so the creation time is the fallback.
DateTime completedAtOf(ServiceRequest r) => r.closedAt ?? r.createdAt;

/// Completed requests among [items].
int completedCount(Iterable<ServiceRequest> items) => items.where((r) => isCompleted(r.status)).length;

/// Completed requests that ended at or after [from].
int completedSince(Iterable<ServiceRequest> items, DateTime from) =>
    items.where((r) => isCompleted(r.status) && !completedAtOf(r).isBefore(from)).length;

bool isActive(RequestStatus s) => switch (s) {
      RequestStatus.finished ||
      RequestStatus.closed ||
      RequestStatus.declinedRepair ||
      RequestStatus.quoteRefused ||
      RequestStatus.resolvedByAdmin ||
      RequestStatus.cancelled =>
        false,
      _ => true,
    };

/// The technician's real upcoming work: not disputed and not waiting on the customer.
bool isWorkable(RequestStatus s) => isActive(s) && s != RequestStatus.priceDisputed && s != RequestStatus.awaitingConfirmation;

/// What belongs on the technician's schedule: every job still open, including one waiting on the
/// customer's confirmation and one in a dispute, because they still sit on his plate. Terminal
/// jobs are out. جدولي and اليوم both read this one list, so a job cannot show in one and not the
/// other. Nothing here depends on an expected arrival time.
bool isScheduleJob(RequestStatus s) => isActive(s);

/// The technician's open jobs in the one order both screens use: a job with an arrival time comes
/// by that time, and a job without one falls back to when it was created.
List<ServiceRequest> scheduledJobs(Iterable<ServiceRequest> items) =>
    items.where((r) => isScheduleJob(r.status)).toList()
      ..sort((a, b) => (a.expectedArrival ?? a.createdAt).compareTo(b.expectedArrival ?? b.createdAt));

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final RequestStatus status;
  @override
  Widget build(BuildContext context) {
    final st = statusStyle(context, status);
    return Pill(statusLabel(status), color: st.color, icon: st.icon);
  }
}

/// Timeline steps by request status. After the repair the customer confirms the amount and rates, then the request closes.
List<TimelineStep> timelineFor(ServiceRequest r, {bool forTechnician = false}) {
  if (r.status == RequestStatus.cancelled) {
    return [
      const TimelineStep('تم استلام الطلب', done: true),
      TimelineStep(forTechnician ? 'الطلب اتلغى قبل التحرك' : 'إنت لغيت الطلب', done: false, current: true),
    ];
  }
  const order = [
    RequestStatus.pending,
    RequestStatus.assigned,
    RequestStatus.onTheWay,
    RequestStatus.arrived,
    RequestStatus.inProgress,
    RequestStatus.awaitingConfirmation,
    RequestStatus.finished,
  ];
  final titles = forTechnician
      ? ['وصل الطلب للإدارة', 'تم تعيينك على الطلب', 'في الطريق للعميل', 'وصلت عند العميل', 'جاري التصليح', 'سجّلت المبلغ ومستني تأكيد العميل', 'تم الانتهاء']
      : ['تم استلام طلبك', 'تم تعيين فني', 'الفني في الطريق', 'الفني وصل', 'جاري التصليح', 'تأكيدك للمبلغ وتقييم الفني', 'تم الانتهاء'];
  final declined = r.status == RequestStatus.declinedRepair;
  final idx = order.indexOf(r.status);
  final steps = <TimelineStep>[];
  if (declined) {
    for (var k = 0; k <= 3; k++) {
      steps.add(TimelineStep(titles[k], subtitle: k == 1 && !forTechnician ? r.technicianName : null, done: true));
    }
    steps.add(TimelineStep(
      forTechnician ? 'العميل رفض التصليح · الحساب سعر الزيارة بس' : 'رفضت التصليح · الحساب سعر الزيارة بس',
      done: true,
    ));
    return steps;
  }
  final current = r.status == RequestStatus.finished ? -1 : idx;
  for (var k = 0; k < titles.length; k++) {
    steps.add(TimelineStep(
      titles[k],
      subtitle: k == 1 && !forTechnician ? r.technicianName : null,
      done: current < 0 ? true : k < current,
      current: k == current,
    ));
  }
  return steps;
}
