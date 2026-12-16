import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../../core/format.dart';
import '../../../core/status_labels.dart';

/// Compact request card: used on home and in my requests.
class RequestCard extends StatelessWidget {
  const RequestCard({super.key, required this.request, this.onTap, this.showCustomer = false});
  final ServiceRequest request;
  final VoidCallback? onTap;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return ZCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          TradeBadge(r.serviceType),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.serviceType, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(r.details, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.z.inkSoft)),
            ]),
          ),
          Icon(Icons.chevron_left_rounded, color: context.z.inkSoft),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Flexible(child: StatusPill(r.status)),
          const SizedBox(width: 8),
          Text('${dayLabel(r.createdAt)} ${timeOf(r.createdAt)}', style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
        ]),
        if (showCustomer || r.technicianName != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Icon(showCustomer ? Icons.person_outline_rounded : Icons.engineering_outlined, size: 18, color: context.z.inkSoft),
            const SizedBox(width: 6),
            Text(showCustomer ? r.customerName : r.technicianName!, style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ],
        if (r.rating != null) ...[const SizedBox(height: 8), StarRow(r.rating!.toDouble(), size: 18)],
      ]),
    );
  }
}
