import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../app/di.dart';
import '../../../core/fees.dart';
import '../../../core/format.dart';
import '../../../core/status_labels.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../customer_requests/presentation/requests_cubit.dart';

/// Job details for the technician plus status buttons for the current status.
class JobDetailsPage extends StatelessWidget {
  const JobDetailsPage({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final user = sl<AuthCubit>().state.user!;
    return BlocProvider(
      create: (_) => RequestsCubit(sl(), user)..load(),
      child: RequestsErrorListener(child: BlocBuilder<RequestsCubit, RequestsState>(
        builder: (context, state) {
          final r = state.items.where((e) => e.id == requestId).firstOrNull;
          if (r == null) return _MissingScaffold(loading: state.loading, error: state.error, onRetry: () => context.read<RequestsCubit>().load());
          final cubit = context.read<RequestsCubit>();
          final st = statusStyle(context, r.status);
          final actions = _actions(context, cubit, r);
          return Scaffold(
            appBar: AppBar(title: Text('شغلانة ${r.serviceType}')),
            bottomNavigationBar: actions.isEmpty ? null : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Column(mainAxisSize: MainAxisSize.min, children: actions))),
            body: ListView(padding: EdgeInsets.fromLTRB(16, 0, 16, actions.isEmpty ? 24 : 150), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: context.z.gradient, borderRadius: Z.r24),
                child: Row(children: [
                  Container(width: 52, height: 52, decoration: BoxDecoration(color: context.z.onHeader.withValues(alpha: .24), shape: BoxShape.circle), child: Icon(st.icon, color: context.z.onHeader, size: 28)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(statusLabel(r.status), style: TextStyle(color: context.z.onHeader, fontSize: 19, fontWeight: FontWeight.w800)),
                    if (r.expectedArrival != null) Text('الميعاد: ${dayLabel(r.expectedArrival!)} ${timeOf(r.expectedArrival!)}', style: const TextStyle(color: Color(0xE6FFFFFF))),
                  ])),
                ]),
              ),
              const SectionHeader('العميل'),
              ZCard(
                child: Column(children: [
                  _Row(Icons.person_rounded, 'الاسم', r.customerName),
                  _Row(Icons.phone_rounded, 'رقم التواصل', r.customerPhone),
                  _Row(Icons.location_on_rounded, 'العنوان', r.address),
                ]),
              ),
              const SectionHeader('المطلوب'),
              ZCard(
                child: Column(children: [
                  Row(children: [TradeBadge(r.serviceType, size: 42), const SizedBox(width: 12), Text(r.serviceType, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))]),
                  const SizedBox(height: 8),
                  _Row(Icons.build_rounded, 'المشكلة', r.details),
                  _Row(Icons.payments_rounded, 'سعر الزيارة المسجّل', '${egp(r.visitFee)} · ${feePolicyShort(r.visitFeeRule)}'),
                  if (r.collectedAmount != null) _Row(Icons.price_check_rounded, 'المبلغ اللي حصّلته', egp(r.collectedAmount!)),
                ]),
              ),
              if (r.status == RequestStatus.arrived || r.status == RequestStatus.inProgress) ...[
                const SizedBox(height: 14),
                ZCard(
                  color: context.z.accentSoft,
                  border: context.z.accent.withValues(alpha: .4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.handshake_rounded, color: context.z.ink),
                    const SizedBox(width: 10),
                    Expanded(child: Text('اتفق مع العميل على التصليح. لو تمام اضغط «ابدأ التصليح»، ولو رفض سجّل الرفض وهتاخد سعر الزيارة ${egp(r.visitFee)} بس.', style: const TextStyle(height: 1.5))),
                  ]),
                ),
              ],
              const SectionHeader('مراحل الشغلانة'),
              ZCard(child: RequestTimeline(timelineFor(r, forTechnician: true))),
              if (r.rating != null) ...[
                const SectionHeader('تقييم العميل'),
                ZCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [StarRow(r.rating!.toDouble(), size: 24), if (r.reviewNote != null && r.reviewNote!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.reviewNote!))])),
              ],
            ]),
          );
        },
      )),
    );
  }

  List<Widget> _actions(BuildContext context, RequestsCubit cubit, ServiceRequest r) => switch (r.status) {
        RequestStatus.assigned => [AppButton(label: 'أنا في الطريق', icon: Icons.directions_car_rounded, onPressed: () => cubit.setStatus(r.id, RequestStatus.onTheWay))],
        RequestStatus.onTheWay => [AppButton(label: 'وصلت عند العميل', icon: Icons.place_rounded, onPressed: () => cubit.setStatus(r.id, RequestStatus.arrived))],
        RequestStatus.arrived => [
            AppButton(label: 'ابدأ التصليح', icon: Icons.build_circle_rounded, onPressed: () => cubit.setStatus(r.id, RequestStatus.inProgress)),
            const SizedBox(height: 8),
            AppButton(label: 'العميل رفض التصليح', outlined: true, onPressed: () => _confirmDecline(context, cubit, r)),
          ],
        RequestStatus.quoted => [
            _Note(
              icon: Icons.hourglass_top_rounded,
              text: 'السعر متسجل (${egp(r.quotedAmount ?? 0)}) ومستني رد العميل.',
            ),
          ],
        RequestStatus.priceDisputed => [
            _Note(
              icon: Icons.gavel_rounded,
              tone: NoteTone.review,
              text: 'مبلغ الشغلانة في مراجعة الإدارة. إنت سجّلت ${egp(r.collectedAmount ?? 0)}، متعملش حاجة لحد ما الإدارة ترد.',
            ),
          ],
        RequestStatus.inProgress => [AppButton(label: 'خلّصت، سجّل المبلغ', icon: Icons.price_check_rounded, onPressed: () => _finish(context, cubit, r))],
        RequestStatus.awaitingConfirmation => [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: context.z.primarySoft, borderRadius: Z.r16),
              child: Row(children: [
                Icon(Icons.hourglass_top_rounded, color: context.z.primaryDark, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text('مستني العميل يأكد ويقيّم', style: TextStyle(color: context.z.primaryDark, fontWeight: FontWeight.w700, fontSize: 13))),
              ]),
            ),
          ],
        _ => const <Widget>[],
      };

  Future<void> _confirmDecline(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('العميل رفض التصليح؟'),
        content: Text('هيتحسب على سعر الزيارة بس (${egp(r.visitFee)})، والطلب هيتقفل كملغي بعد الفحص.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد'))],
      ),
    );
    if (ok == true) cubit.declineRepair(r.id);
  }

  Future<void> _finish(BuildContext context, RequestsCubit cubit, ServiceRequest r) async {
    final price = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.z.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('المبلغ اللي حصّلته من العميل', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('اكتب المبلغ اللي خدته منه بعد ما خلّصت. العميل هيشوفه ويأكده ويقيّمك، وبعدها الشغلانة بتقفل.', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, height: 1.5)),
          const SizedBox(height: 16),
          AppTextField(controller: price, label: 'المبلغ بالجنيه', keyboardType: TextInputType.number, icon: Icons.payments_outlined),
          const SizedBox(height: 4),
          Text('سعر الزيارة المسجّل ${egp(r.visitFee)} · ${feePolicyShort(r.visitFeeRule)}', textAlign: TextAlign.center, style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
          const SizedBox(height: 14),
          AppButton(
            label: 'إرسال للعميل',
            onPressed: () {
              final v = num.tryParse(price.text.trim());
              if (v == null || v <= 0) return;
              cubit.finish(r.id, v);
              Navigator.pop(ctx);
            },
          ),
        ]),
      ),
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


enum NoteTone { normal, review }

/// A status line for the technician: no button, it just tells him where he stands.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.tone = NoteTone.normal});
  final IconData icon;
  final String text;
  final NoteTone tone;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final review = tone == NoteTone.review;
    final c = review ? z.ink : z.primaryDark;
    final bg = review ? z.accentSoft : z.primarySoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: Z.r16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: review ? z.accent : c, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 13, height: 1.45))),
      ]),
    );
  }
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
