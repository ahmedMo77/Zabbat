import 'package:domain_shared/domain_shared.dart';

import 'format.dart';

/// Explains the visit-fee rule the admin sets, in words the customer understands.
String feePolicyShort(VisitFeeRule r) => switch (r) {
      VisitFeeRule.add => 'سعر الفحص بيتضاف على سعر التصليح',
      VisitFeeRule.deduct => 'سعر الفحص بيتحسب جوه سعر التصليح',
      VisitFeeRule.waive => 'الفحص مجاني وبتدفع سعر المشكلة بس',
    };

String feePolicyExplain(VisitFeeRule r) => switch (r) {
      VisitFeeRule.add => 'هتدفع سعر الفحص لوحده، وزيه سعر التصليح اللي هيتحدد بعد ما الفني يشوف المشكلة.',
      VisitFeeRule.deduct => 'مش هتدفع الفحص زيادة، سعر التصليح اللي هتدفعه بيشمل الفحص.',
      VisitFeeRule.waive => 'مش هتدفع حاجة على الفحص، وهتدفع سعر المشكلة بس لو اتحلت.',
    };

/// Short line: "100 EGP inspection - the inspection fee is added to the repair price".
String feeLine(AppSettings s) => '${egp(s.visitFee)} فحص · ${feePolicyShort(s.visitFeeRule)}';

/// The amount the technician recorded (what he collected from the customer), shown to the customer before confirming.
String collectedLine(ServiceRequest r) => switch (r.visitFeeRule) {
      VisitFeeRule.add => 'المبلغ ده شامل الفحص والتصليح.',
      VisitFeeRule.deduct => 'المبلغ ده شامل الفحص والتصليح، والفحص مش محسوب زيادة.',
      VisitFeeRule.waive => 'المبلغ ده سعر المشكلة بس، والفحص مجاني.',
    };
