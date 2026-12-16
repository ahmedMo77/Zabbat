import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/fees.dart';
import '../../../core/format.dart';
import '../../../core/status_labels.dart';
import '../../auth/presentation/auth_cubit.dart';
import 'requests_cubit.dart';

/// Request details for the customer: status, technician, money, timeline and actions.
class RequestDetailsPage extends StatefulWidget {
  const RequestDetailsPage({super.key, required this.requestId});
  final String requestId;
  @override
  State<RequestDetailsPage> createState() => _RequestDetailsPageState();
}

class _RequestDetailsPageState extends State<RequestDetailsPage> {
  bool _saved = false;
  AppSettings? _settings;
  Technician? _tech;

  /// The request fetched straight by id. It is the fallback when the list the page loaded does
  /// not carry this request (a request that closed while the list was stale, for example), so
  /// the customer can always open his own request.
  ServiceRequest? _self;
  String? _selfError;
  bool _fetchingSelf = true;

  @override
  void initState() {
    super.initState();
    sl<SettingsRepository>().settings().then((s) {
      if (mounted) setState(() => _settings = s);
    });
    _fetchSelf();
  }

  Future<void> _fetchSelf() async {
    final res = await sl<RequestRepository>().requestById(widget.requestId);
    if (!mounted) return;
    setState(() {
      _fetchingSelf = false;
      res.when(ok: (r) => _self = r, err: (f) => _selfError = f.message);
    });
  }

  Future<void> _loadExtras(String? techId) async {
    if (techId == null) {
      if (mounted) setState(() => _tech = null);
      return;
    }
    final t = await sl<TechnicianRepository>().technician(techId);
    final ids = await sl<ProfileRepository>().savedTechnicianIds(sl<AuthCubit>().state.user!.id);
    if (!mounted) return;
    setState(() {
      _tech = t;
      _saved = ids.contains(techId);
    });
  }

  Future<void> _toggleSaved(String techId) async {
    await sl<ProfileRepository>().toggleSavedTechnician(sl<AuthCubit>().state.user!.id, techId);
    await _loadExtras(techId);
  }

  @override
  Widget build(BuildContext context) {
    final user = sl<AuthCubit>().state.user!;
    return BlocProvider(
      create: (_) => RequestsCubit(sl(), user)..load(),
      child: RequestsErrorListener(child: BlocConsumer<RequestsCubit, RequestsState>(
        listenWhen: (a, b) => a.items != b.items,
        listener: (_, state) => _loadExtras(state.items.where((e) => e.id == widget.requestId).firstOrNull?.technicianId),
        builder: (context, state) {
          final r = state.items.where((e) => e.id == widget.requestId).firstOrNull ?? _self;
          if (r == null) {
            return _MissingScaffold(
              loading: state.loading || _fetchingSelf,
              error: state.error ?? _selfError,
              onRetry: () {
                context.read<RequestsCubit>().load();
                _fetchSelf();
              },
            );
          }
          final cubit = context.read<RequestsCubit>();
          final st = statusStyle(context, r.status);
          final settings = _settings;
          // If we navigate to another request on the same page, do not show the previous technician's data.
          final tech = (_tech != null && _tech!.id == r.technicianId) ? _tech : null;
          return Scaffold(
            appBar: AppBar(title: Text('طلب ${r.serviceType}')),
            body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: context.z.gradient, borderRadius: Z.r24),
                child: Row(children: [
                  Container(width: 52, height: 52, decoration: BoxDecoration(color: context.z.onHeader.withValues(alpha: .24), shape: BoxShape.circle), child: Icon(st.icon, color: context.z.onHeader, size: 28)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(statusLabel(r.status), style: TextStyle(color: context.z.onHeader, fontSize: 19, fontWeight: FontWeight.w800)),
                      Text('طلب رقم ${r.number.isNotEmpty ? r.number : (r.id.length > 8 ? r.id.substring(0, 8).toUpperCase() : r.id)} · ${dayLabel(r.createdAt)} ${timeOf(r.createdAt)}', style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
              if (r.status == RequestStatus.awaitingConfirmation) ...[
                const SizedBox(height: 14),
                _ConfirmCard(
                  request: r,
                  onConfirm: () => _confirmAmount(context, cubit, r),
                  onDispute: () => _dispute(context, cubit, r),
                ),
              ],
              if (r.status == RequestStatus.priceDisputed) ...[
                const SizedBox(height: 14),
                _ConflictCard(request: r),
              ],
              if (r.status == RequestStatus.declinedRepair || r.status == RequestStatus.quoteRefused) ...[
                const SizedBox(height: 14),
                _ClosedAfterInspectionCard(request: r),
              ],
              if ((r.status == RequestStatus.closed ||
                      r.status == RequestStatus.resolvedByAdmin ||
                      r.status == RequestStatus.priceDisputed) &&
                  r.rating == null) ...[
                const SizedBox(height: 14),
                ZCard(
                  color: context.z.primarySoft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('الشغلانة اتقفلت', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    const SizedBox(height: 6),
                    Text('قيّم ${r.technicianName ?? 'الفني'} وقولنا رأيك في الشغل.', style: TextStyle(color: context.z.inkSoft, height: 1.45)),
                    const SizedBox(height: 12),
                    AppButton(label: 'قيّم الفني', icon: Icons.star_rounded, onPressed: () => _rate(context, cubit, r)),
                  ]),
                ),
              ],
              const SectionHeader('الفلوس'),
              _MoneyCard(request: r, settings: settings),
              if (r.technicianName != null) ...[
                const SectionHeader('الفني'),
                _TechnicianCard(
                  request: r,
                  tech: tech,
                  saved: _saved,
                  onOpen: r.technicianId == null ? null : () => context.push('/customer/technician/${r.technicianId}'),
                  onToggleSaved: r.technicianId == null ? null : () => _toggleSaved(r.technicianId!),
                ),
              ],
              const SectionHeader('مراحل الطلب'),
              ZCard(child: RequestTimeline(timelineFor(r))),
              const SectionHeader('التفاصيل'),
              ZCard(
                child: Column(children: [
                  _Row(Icons.build_rounded, 'المشكلة', r.details),
                  _Row(Icons.location_on_rounded, 'العنوان', r.address),
                  if (r.customerPhone.isNotEmpty) _Row(Icons.phone_iphone_rounded, 'رقم التواصل', r.customerPhone),
                  _Row(Icons.event_rounded, 'اتطلب في', '${dayLabel(r.createdAt)} ${timeOf(r.createdAt)}'),
                ]),
              ),
              if (r.rating != null) ...[
                const SectionHeader('تقييمك'),
                ZCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    StarRow(r.rating!.toDouble(), size: 26),
                    if (r.reviewNote != null && r.reviewNote!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.reviewNote!, style: const TextStyle(height: 1.5))),
                  ]),
                ),
              ],
              if (r.canCancel) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => _cancel(context, cubit, r),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.z.danger,
                    side: BorderSide(color: context.z.danger.withValues(alpha: .5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('إلغاء الطلب', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('تقدر تلغي مجانًا لحد ما الفني يتحرك. بعد كده الإلغاء بيتسجل بعد الفحص.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
                ),
              ],
            ]),
          );
        },
      )),
    );
  }

  /// The customer confirms the amount the technician collected. A different number becomes a dispute for the admin.
  Future<void> _confirmAmount(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final amount = TextEditingController(text: (r.collectedAmount ?? 0).toString());
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.z.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('المبلغ اللي دفعته', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${r.technicianName ?? 'الفني'} سجّل ${egp(r.collectedAmount ?? 0)}. اكتب اللي دفعته فعلاً وأكّده.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, height: 1.5)),
          const SizedBox(height: 16),
          AppTextField(controller: amount, label: 'المبلغ بالجنيه', keyboardType: TextInputType.number, icon: Icons.payments_outlined),
          const SizedBox(height: 4),
          Text('لو الرقم مختلف، الطلب بيروح للإدارة تراجعه.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
          const SizedBox(height: 14),
          AppButton(
            label: 'تأكيد المبلغ',
            icon: Icons.check_rounded,
            onPressed: () async {
              final v = num.tryParse(amount.text.trim());
              if (v == null || v < 0) return;
              final updated = await cubit.confirmAmount(r.id, v);
              if (ctx.mounted) Navigator.pop(ctx);
              if (updated == null || !context.mounted) return;
              // The rating opens the moment the confirmation lands, whichever way it went: the
              // request closed, or the amount became a dispute the admin settles in the background.
              if (updated.status != RequestStatus.awaitingConfirmation) {
                await _rate(context, cubit, updated);
              }
            },
          ),
        ]),
      ),
    );
  }

  /// Rating after the job closes. Fully separate from money.
  Future<void> _rate(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final note = TextEditingController();
    var rating = 5;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.z.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('قيّم ${r.technicianName ?? 'الفني'}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('رأيك بيساعدنا نختار الفنيين الصح.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft)),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(iconSize: 42, onPressed: () => setState(() => rating = i), icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, color: context.z.accent)),
            ]),
            const SizedBox(height: 8),
            AppTextField(controller: note, label: 'ملاحظاتك (اختياري)', maxLines: 3),
            AppButton(
              label: 'إرسال التقييم',
              icon: Icons.check_rounded,
              onPressed: () {
                cubit.rate(r.id, rating, note.text.trim());
                Navigator.pop(ctx);
              },
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _dispute(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عندك اعتراض على المبلغ؟'),
        content: const Text('هنبلّغ الإدارة بالاعتراض والمبلغ اللي الفني سجّله، والطلب بيفضل مستني لحد ما يتم الاتفاق.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابعت الاعتراض')),
        ],
      ),
    );
    if (ok == true) cubit.dispute(r.id);
  }

  Future<void> _cancel(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تلغي الطلب؟'),
        content: const Text('الفني لسه متحركش، فمش هتدفع أي حاجة. لو محتاج الخدمة بعدين تقدر تطلب تاني.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إلغاء الطلب')),
        ],
      ),
    );
    if (ok == true) cubit.cancel(r.id);
  }
}

/// Amount confirmation card after the repair: the customer approves and rates, then the request closes.
/// The customer refused the repair after the inspection: the request is closed for good and only
/// the visit fee is charged. There is nothing left to do on it.
class _ClosedAfterInspectionCard extends StatelessWidget {
  const _ClosedAfterInspectionCard({required this.request});
  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return ZCard(
      color: context.z.accentSoft,
      border: context.z.accent.withValues(alpha: .45),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.do_not_disturb_on_rounded, color: context.z.ink),
          const SizedBox(width: 8),
          Expanded(child: Text('الطلب اتقفل بعد الفحص', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: context.z.ink))),
        ]),
        const SizedBox(height: 10),
        Text(
          'رفضت التصليح، فالفني مكتبش الشغل. الحساب وقف على سعر الزيارة ${egp(r.visitFee)} بس.',
          style: TextStyle(height: 1.5, color: context.z.ink),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: context.z.surface, borderRadius: Z.r16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('اللي اتحسب عليك', style: TextStyle(color: context.z.inkSoft)),
            Text(egp(r.visitFee), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: context.z.primaryDark)),
          ]),
        ),
      ]),
    );
  }
}

/// The request went to the admin because of an amount difference. The customer cannot enter a second number.
class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.request});
  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final diff = r.shortfall;
    return ZCard(
      color: context.z.accentSoft,
      border: context.z.accent.withValues(alpha: .6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.gavel_rounded, color: context.z.accent),
          const SizedBox(width: 8),
          Expanded(child: Text('المبلغ في مراجعة الإدارة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: context.z.ink))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _Mini(label: 'سجّله الفني', value: egp(r.collectedAmount ?? 0))),
          // The customer may object without naming a figure. Zero would read as "I paid nothing".
          if (r.confirmedAmount == null)
            const Expanded(child: _Mini(label: 'ردّك', value: 'اعترض'))
          else
            Expanded(child: _Mini(label: 'أكّدته إنت', value: egp(r.confirmedAmount!))),
        ]),
        if (diff != null) ...[
          const SizedBox(height: 10),
          Text('الفرق ${egp(diff)}${(r.conflictDelta ?? 0) < 0 ? ' ناقص' : ' زيادة'} · الإدارة هتراجعه وترد عليك.', style: TextStyle(color: context.z.ink, fontWeight: FontWeight.w700, fontSize: 13, height: 1.45)),
        ],
        const SizedBox(height: 8),
        Text('مش محتاج تعمل حاجة دلوقتي.', style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
      ]),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(label, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ]);
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({required this.request, required this.onConfirm, this.onDispute});
  final ServiceRequest request;
  final VoidCallback onConfirm;
  final VoidCallback? onDispute;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return ZCard(
      color: context.z.accentSoft,
      border: context.z.accent.withValues(alpha: .45),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.fact_check_rounded, color: context.z.ink),
          const SizedBox(width: 8),
          Expanded(child: Text('${r.technicianName ?? 'الفني'} خلّص التصليح', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: context.z.surface, borderRadius: Z.r16),
          child: Column(children: [
            Text('المبلغ اللي حصّله منك', style: TextStyle(color: context.z.inkSoft)),
            Text(egp(r.collectedAmount ?? 0), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: context.z.primaryDark)),
            const SizedBox(height: 4),
            Text(collectedLine(r), textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5, height: 1.45)),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('راجع المبلغ، ولو تمام أكّده. لو مش هو، اكتب اللي دفعته فعلاً وهيتراجع عند الإدارة.', style: TextStyle(height: 1.5)),
        const SizedBox(height: 12),
        AppButton(label: 'أكّد المبلغ', icon: Icons.check_circle_rounded, onPressed: onConfirm),
        if (r.priceDisputed) ...[
          const SizedBox(height: 10),
          Row(children: [Icon(Icons.info_rounded, size: 18, color: context.z.accent), SizedBox(width: 6), Expanded(child: Text('اعتراضك على المبلغ وصل للإدارة وهي هتتواصل معاك.', style: TextStyle(color: context.z.ink, fontWeight: FontWeight.w700, fontSize: 12.5)))]),
        ] else if (onDispute != null)
          TextButton(onPressed: onDispute, child: Text('عندي اعتراض على المبلغ', style: TextStyle(color: context.z.inkSoft, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

/// Money card: inspection fee, admin rule, admin note and the collected amount.
class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.request, required this.settings});
  final ServiceRequest request;
  final AppSettings? settings;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final s = settings;
    final paid = isCompleted(r.status) || r.status == RequestStatus.declinedRepair || r.status == RequestStatus.quoteRefused;
    return ZCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.payments_rounded, color: context.z.primary),
          const SizedBox(width: 10),
          const Expanded(child: Text('سعر الزيارة والفحص', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          Text(egp(r.visitFee), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: context.z.primaryDark)),
        ]),
        const SizedBox(height: 6),
        Text(feePolicyShort(r.visitFeeRule), style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
        if (s != null && s.visitFeeNote.trim().isNotEmpty && !s.visitFeeNote.contains(r.visitFee.toStringAsFixed(0))) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_rounded, size: 18, color: context.z.primaryDark),
              const SizedBox(width: 8),
              Expanded(child: Text('ملاحظة الإدارة: ${s.visitFeeNote}', style: const TextStyle(height: 1.5, fontSize: 13))),
            ]),
          ),
        ],
        if (r.collectedAmount != null && r.status != RequestStatus.finished && r.status != RequestStatus.awaitingConfirmation) ...[
          const Divider(height: 24),
          Row(children: [
            Text('المبلغ اللي الفني حصّله', style: TextStyle(color: context.z.inkSoft)),
            const Spacer(),
            Text(egp(r.collectedAmount!), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ]),
          const SizedBox(height: 4),
          Text(collectedLine(r), style: TextStyle(color: context.z.inkSoft, fontSize: 12.5, height: 1.45)),
        ],
        if (paid) ...[
          const Divider(height: 24),
          Row(children: [
            Text(r.status == RequestStatus.declinedRepair ? 'المدفوع (زيارة فقط)' : 'إجمالي اللي دفعته', style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(egp(r.collected), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: context.z.primary)),
          ]),
        ],
      ]),
    );
  }
}

/// Technician card: more detail for the customer plus an entry point to the full technician profile.
class _TechnicianCard extends StatelessWidget {
  const _TechnicianCard({required this.request, required this.tech, required this.saved, this.onOpen, this.onToggleSaved});
  final ServiceRequest request;
  final Technician? tech;
  final bool saved;
  final VoidCallback? onOpen;
  final VoidCallback? onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final t = tech;
    final name = t?.name ?? r.technicianName ?? '';
    return ZCard(
      onTap: onOpen,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          TradeBadge(t?.serviceType ?? r.serviceType, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                if (t?.verified ?? true) ...[const SizedBox(width: 4), Icon(Icons.verified_rounded, size: 17, color: context.z.primary)],
              ]),
              Text('${t?.serviceType ?? r.serviceType}${t == null ? '' : ' · ${t.area}'}', style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
              if (t != null) Padding(padding: const EdgeInsets.only(top: 3), child: Row(children: [StarRow(t.rating, size: 15), const SizedBox(width: 6), Flexible(child: Text('${t.rating.toStringAsFixed(1)} · ${t.completedJobs} شغلانة', overflow: TextOverflow.ellipsis, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)))])),
            ]),
          ),
          if (onToggleSaved != null)
            IconButton(
              tooltip: 'فنيي المفضل',
              onPressed: onToggleSaved,
              icon: Icon(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: saved ? context.z.danger : context.z.inkSoft),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.phone_rounded, size: 18, color: context.z.primary),
          const SizedBox(width: 6),
          Expanded(child: Text(r.technicianPhone ?? t?.phone ?? '', style: const TextStyle(fontWeight: FontWeight.w600))),
          if (r.expectedArrival != null && r.status == RequestStatus.assigned)
            Text('الوصول ${dayLabel(r.expectedArrival!)} ${timeOf(r.expectedArrival!)}', style: TextStyle(color: context.z.primary, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
        if (onOpen != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('شوف ملف الفني وتقييماته', style: TextStyle(color: context.z.primary, fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ],
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: context.z.primary),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(color: context.z.inkSoft, fontSize: 13)), Text(value, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4))])),
        ]),
      );
}

/// Instead of a page that spins forever: tell the user the request is gone and give him a refresh button.
class _MissingScaffold extends StatelessWidget {
  const _MissingScaffold({required this.loading, required this.error, required this.onRetry});
  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: loading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.search_off_rounded, size: 46, color: context.z.inkSoft),
                    const SizedBox(height: 14),
                    Text(
                      error ?? 'الطلب مش موجود أو مش متاح ليك دلوقتي',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.z.inkSoft, fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(onPressed: onRetry, child: const Text('حدّث')),
                  ]),
                ),
        ),
      );
}
