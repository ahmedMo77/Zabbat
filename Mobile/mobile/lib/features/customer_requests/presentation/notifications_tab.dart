import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../core/format.dart';
import '../../../core/status_labels.dart';
import 'requests_cubit.dart';

/// Customer notifications. For now they are built from request state (mock); later they come from the API.
class NotificationsTab extends StatelessWidget {
  const NotificationsTab({super.key});

  String _text(ServiceRequest r) => switch (r.status) {
        RequestStatus.pending => 'استلمنا طلب ${r.serviceType}. الإدارة بتختارلك فني.',
        RequestStatus.assigned => '${r.technicianName} هو فني طلب ${r.serviceType}${r.expectedArrival == null ? '' : '، الوصول ${dayLabel(r.expectedArrival!)} ${timeOf(r.expectedArrival!)}'}.',
        RequestStatus.onTheWay => '${r.technicianName} في الطريق ليك.',
        RequestStatus.arrived => '${r.technicianName} وصل.',
        RequestStatus.inProgress => 'التصليح شغال في طلب ${r.serviceType}.',
        RequestStatus.awaitingConfirmation => '${r.technicianName} خلّص التصليح وسجّل ${egp(r.collectedAmount ?? 0)}. راجع المبلغ وأكّده وقيّم الفني.',
        RequestStatus.quoted => '${r.technicianName} سجّل سعر التصليح ${egp(r.quotedAmount ?? 0)} لطلب ${r.serviceType}.',
        RequestStatus.finished => 'تم إنهاء طلب ${r.serviceType}. شكراً لاستخدامك ظبّط.',
        RequestStatus.quoteRefused => 'طلب ${r.serviceType} اتقفل. الحساب سعر الزيارة ${egp(r.visitFee)} بس.',
        RequestStatus.priceDisputed => 'مبلغ طلب ${r.serviceType} اتحوّل للإدارة لمراجعة الفرق.',
        RequestStatus.closed => 'تم إنهاء طلب ${r.serviceType}. شكراً لاستخدامك ظبّط.',
        RequestStatus.resolvedByAdmin => 'الإدارة حسمت اعتراض طلب ${r.serviceType}.',
        RequestStatus.declinedRepair => 'الطلب اتقفل بعد الفحص. الحساب سعر الزيارة ${egp(r.visitFee)} بس.',
        RequestStatus.cancelled => 'تم إلغاء طلب ${r.serviceType}.',
      };

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: BlocBuilder<RequestsCubit, RequestsState>(
          builder: (context, state) {
            final items = state.items.take(12).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 12), child: Text('الإشعارات', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
              Expanded(
                child: items.isEmpty
                    ? const EmptyState(icon: Icons.notifications_none_rounded, title: 'مفيش إشعارات', subtitle: 'هتلاقي هنا كل جديد في طلباتك.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final r = items[i];
                          final st = statusStyle(context, r.status);
                          return ZCard(
                            onTap: () => context.push('/customer/request/${r.id}'),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(width: 42, height: 42, decoration: BoxDecoration(color: st.color.withValues(alpha: .14), shape: BoxShape.circle), child: Icon(st.icon, color: st.color, size: 22)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(_text(r), style: const TextStyle(height: 1.45, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(ago(r.createdAt), style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
                                ]),
                              ),
                            ]),
                          );
                        },
                      ),
              ),
            ]);
          },
        ),
      );
}
