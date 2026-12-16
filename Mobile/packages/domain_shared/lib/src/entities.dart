import 'package:equatable/equatable.dart';

enum UserRole { customer, technician }

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    required this.role,
    this.defaultAddress = '',
  });

  final String id;
  final String name;

  /// The only login identity is the email now.
  final String email;

  /// The mobile number registered on the account (the admin enters it for a technician).
  /// For customers the numbers live in [ContactPhone], and this stays empty when there is no primary number.
  final String phone;
  final UserRole role;

  /// The default address the customer edits from the my-details screen.
  final String defaultAddress;

  AppUser copyWith({String? name, String? email, String? phone, String? defaultAddress}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        role: role,
        defaultAddress: defaultAddress ?? this.defaultAddress,
      );

  @override
  List<Object?> get props => [id, name, email, phone, role, defaultAddress];
}

/// One rating a customer left for this technician.
class TechnicianRating {
  const TechnicianRating({
    required this.requestNumber,
    required this.stars,
    required this.customerName,
    required this.createdAt,
    this.comment,
  });
  final String requestNumber;
  final int stars;
  final String customerName;
  final DateTime createdAt;
  final String? comment;
}

/// The technician's own ratings, as the API reports them: counted over every rated job, not over
/// the requests this session happens to have loaded.
class TechnicianRatings {
  const TechnicianRatings({required this.average, required this.count, required this.recent});
  const TechnicianRatings.empty()
      : average = 0,
        count = 0,
        recent = const [];

  final double average;
  final int count;
  final List<TechnicianRating> recent;

  bool get hasRatings => count > 0;
}

/// The result of a sign-up. The backend sends a code to the email, so a new account is
/// [pendingVerification] until the customer types that code; [verified] means the account is
/// ready and the caller already holds the signed-in user.
class RegisterOutcome {
  const RegisterOutcome.pendingVerification({required this.email, required this.expiresInMinutes})
      : user = null;
  const RegisterOutcome.verified(AppUser this.user)
      : email = '',
        expiresInMinutes = 0;

  final AppUser? user;
  final String email;
  final int expiresInMinutes;

  bool get needsVerification => user == null;
}

/// A verification code sent to the customer (changing a number or an email).
/// [devCode] is only returned in the development environment, where the backend returns the code.
class OtpChallenge {
  const OtpChallenge({required this.expiresInMinutes, this.devCode});
  final int expiresInMinutes;
  final String? devCode;
}

/// Request statuses. The admin assigns the technician, the technician updates the rest, and the customer confirms and rates.
///
/// [awaitingConfirmation]: the technician finished the repair and recorded the amount he collected from the customer,
/// and is waiting for the customer to confirm the amount and rate. There is no approval before the repair any more.
/// [declinedRepair]: the customer refused the repair after inspection, the technician collected the visit fee, and the request closed.
/// [cancelled]: the customer cancelled the request before the technician moved.
enum RequestStatus {
  pending,
  assigned,
  onTheWay,
  arrived,
  inProgress,

  /// The technician recorded the repair price and is waiting for the customer to approve it.
  quoted,
  awaitingConfirmation,
  finished,

  /// The customer refused the repair price, only the visit fee is collected and the request closed.
  declinedRepair,

  /// The customer refused the price from the app (same meaning as [declinedRepair], but from the newer flow).
  quoteRefused,

  /// The customer objected to the amount the technician collected, or the two amounts differ. The decision is the admin's.
  priceDisputed,

  /// Closed after the customer confirmed the same amount the technician collected.
  closed,

  /// The admin settled the objection.
  resolvedByAdmin,
  cancelled,
}

/// The visit-fee rule when the customer approves the repair (an admin setting).
/// [add]: the inspection fee is added to the repair price.
/// [deduct]: it is counted inside the repair price (not on top of it).
/// [waive]: the inspection is free and the customer pays only the problem price.
enum VisitFeeRule { add, deduct, waive }

class ServiceRequest extends Equatable {
  const ServiceRequest({
    required this.id,
    required this.serviceType,
    required this.details,
    required this.address,
    required this.visitFee,
    required this.visitFeeRule,
    required this.status,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.createdAt,
    this.number = '',
    this.technicianId,
    this.technicianName,
    this.technicianPhone,
    this.expectedArrival,
    this.collectedAmount,
    this.rating,
    this.reviewNote,
    this.priceDisputed = false,
    this.photoUrls = const [],
    this.quotedAmount,
    this.confirmedAmount,
    this.conflictReason,
    this.conflictDelta,
    this.customerConfirmed = false,
    this.finalAmount,
    this.resolution,
    this.repairAmount,
    this.statusLabel = '',
    this.closedAt,
  });

  final String id;

  /// The request number the backend generates for display (ZB-20261205-0001). Empty in mock data.
  final String number;
  final String serviceType;
  final String details;
  final String address;

  /// The visit fee is copied onto the request at creation time.
  final num visitFee;
  final VisitFeeRule visitFeeRule;
  final RequestStatus status;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final DateTime createdAt;
  final String? technicianId;
  final String? technicianName;
  final String? technicianPhone;
  final DateTime? expectedArrival;

  /// The amount the technician collected from the customer when done (the technician enters it himself).
  final num? collectedAmount;
  final int? rating;
  final String? reviewNote;

  /// The customer objected to the amount the technician recorded.
  final bool priceDisputed;
  final List<String> photoUrls;

  /// The repair price the technician quoted to the customer before starting.
  final num? quotedAmount;

  /// The amount the customer confirmed on his side (compared with what the technician collected).
  final num? confirmedAmount;

  /// The dispute reason when the request went to the admin: amount_mismatch or customer_objection.
  final String? conflictReason;

  /// The amount the customer confirmed minus what the technician collected. Negative = the customer confirmed less (a shortfall).
  final num? conflictDelta;

  /// The customer did confirm the amount.
  final bool customerConfirmed;

  /// The final amount after the admin settled it.
  final num? finalAmount;

  /// upheld or adjusted.
  final String? resolution;

  /// The amount the technician collected minus the visit fee (which belongs to the repair itself).
  final num? repairAmount;

  /// The status name in Arabic, as the backend sends it.
  final String statusLabel;

  /// When the request closed. Null on older rows, and the screens fall back to [createdAt].
  final DateTime? closedAt;

  ServiceRequest copyWith({
    RequestStatus? status,
    String? technicianId,
    String? technicianName,
    String? technicianPhone,
    DateTime? expectedArrival,
    num? collectedAmount,
    int? rating,
    String? reviewNote,
    bool? priceDisputed,
    num? quotedAmount,
    num? confirmedAmount,
    String? conflictReason,
    num? conflictDelta,
    bool? customerConfirmed,
    num? finalAmount,
    String? resolution,
    num? repairAmount,
    String? statusLabel,
    DateTime? closedAt,
  }) =>
      ServiceRequest(
        id: id,
        number: number,
        serviceType: serviceType,
        details: details,
        address: address,
        visitFee: visitFee,
        visitFeeRule: visitFeeRule,
        status: status ?? this.status,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        createdAt: createdAt,
        technicianId: technicianId ?? this.technicianId,
        technicianName: technicianName ?? this.technicianName,
        technicianPhone: technicianPhone ?? this.technicianPhone,
        expectedArrival: expectedArrival ?? this.expectedArrival,
        collectedAmount: collectedAmount ?? this.collectedAmount,
        rating: rating ?? this.rating,
        reviewNote: reviewNote ?? this.reviewNote,
        priceDisputed: priceDisputed ?? this.priceDisputed,
        photoUrls: photoUrls,
        quotedAmount: quotedAmount ?? this.quotedAmount,
        confirmedAmount: confirmedAmount ?? this.confirmedAmount,
        conflictReason: conflictReason ?? this.conflictReason,
        conflictDelta: conflictDelta ?? this.conflictDelta,
        customerConfirmed: customerConfirmed ?? this.customerConfirmed,
        finalAmount: finalAmount ?? this.finalAmount,
        resolution: resolution ?? this.resolution,
        repairAmount: repairAmount ?? this.repairAmount,
        statusLabel: statusLabel ?? this.statusLabel,
        closedAt: closedAt ?? this.closedAt,
      );

  /// The customer can cancel as long as the technician has not moved (the request is still with the admin or just assigned).
  bool get canCancel => status == RequestStatus.pending || status == RequestStatus.assigned;

  /// The amount recorded on the platform: what the technician collected, or the visit fee if the repair was refused.
  num get collected => switch (status) {
        RequestStatus.declinedRepair || RequestStatus.quoteRefused => visitFee,
        RequestStatus.finished => collectedAmount ?? 0,
        RequestStatus.closed || RequestStatus.resolvedByAdmin => finalAmount ?? confirmedAmount ?? collectedAmount ?? 0,
        _ => 0,
      };

  /// The gap between what the technician collected and what the customer confirmed, if any.
  /// Negative means the customer confirmed less - shown as a shortfall, not as a negative number.
  num? get shortfall {
    final d = conflictDelta;
    if (d == null || d == 0) return null;
    return d.abs();
  }

  /// The request needs an admin decision.
  bool get needsAdminDecision => status == RequestStatus.priceDisputed;

  /// Waiting for the customer to confirm the amount.
  bool get awaitingCustomerConfirmation => status == RequestStatus.awaitingConfirmation;

  /// Waiting for the customer to approve the repair price.
  bool get awaitingQuoteAnswer => status == RequestStatus.quoted;

  @override
  List<Object?> get props => [id, status, quotedAmount, collectedAmount, confirmedAmount, conflictDelta, finalAmount, rating, technicianId, priceDisputed, resolution, closedAt];
}

/// The admin settings shown to the customer in the app.
class AppSettings extends Equatable {
  const AppSettings({
    required this.visitFee,
    required this.visitFeeRule,
    this.visitFeeNote = '',
  });

  final num visitFee;
  final VisitFeeRule visitFeeRule;

  /// An optional note the admin writes, shown to the customer as is.
  final String visitFeeNote;

  @override
  List<Object?> get props => [visitFee, visitFeeRule, visitFeeNote];
}

/// The technician data the customer sees (the technician profile).
class Technician extends Equatable {
  const Technician({
    required this.id,
    required this.name,
    required this.phone,
    required this.serviceType,
    required this.rating,
    required this.completedJobs,
    required this.experienceYears,
    required this.area,
    this.bio = '',
    this.verified = true,
    this.reviews = const [],
  });

  final String id;
  final String name;
  final String phone;
  final String serviceType;
  final double rating;
  final int completedJobs;
  final int experienceYears;
  final String area;
  final String bio;
  final bool verified;
  final List<TechnicianReview> reviews;

  @override
  List<Object?> get props => [id, name, rating, completedJobs];
}

class TechnicianReview extends Equatable {
  const TechnicianReview({
    required this.rating,
    required this.customerName,
    required this.createdAt,
    this.note = '',
  });

  final int rating;
  final String customerName;
  final DateTime createdAt;
  final String note;

  @override
  List<Object?> get props => [rating, customerName, createdAt, note];
}

class UserAddress extends Equatable {
  const UserAddress({required this.id, required this.label, required this.text});
  final String id;
  final String label;
  final String text;
  @override
  List<Object?> get props => [id, label, text];
}

/// The customer's contact numbers. The customer adds them from the profile and picks one of them
/// when ordering a service (or types a new number for this order only).
class ContactPhone extends Equatable {
  const ContactPhone({required this.id, required this.phone, this.label = '', this.isDefault = false});

  final String id;
  final String phone;

  /// An optional label: home, work, dad...
  final String label;

  /// Only one number is the default, and it is the one pre-selected at order time.
  final bool isDefault;

  ContactPhone copyWith({String? phone, String? label, bool? isDefault}) => ContactPhone(
        id: id,
        phone: phone ?? this.phone,
        label: label ?? this.label,
        isDefault: isDefault ?? this.isDefault,
      );

  @override
  List<Object?> get props => [id, phone, label, isDefault];
}

/// Registration data: email, password and name only. No mobile number and no verification code.
class RegisterData {
  const RegisterData({required this.name, required this.email, required this.password});
  final String name;
  final String email;
  final String password;
}
