import 'package:core_shared/core_shared.dart';
import 'entities.dart';

/// Sign-in and sign-up with email and password only. No mobile number anywhere in the flow.
abstract interface class AuthRepository {
  /// Sign in with email plus password.
  /// A suspended technician gets Err with a clear message. Technician accounts are created by the admin only.
  Future<Result<AppUser>> login(String email, String password);

  /// Register a new customer with email, password and name. The backend sends a verification code
  /// to that email, so this returns [RegisterOutcome.pendingVerification] until it is confirmed.
  Future<Result<RegisterOutcome>> register(RegisterData data);

  /// Confirm the code sent at sign-up. Returns the signed-in user, exactly like a login.
  Future<Result<AppUser>> confirmRegistration({required String email, required String code});

  /// Ask for a fresh sign-up code for the same email.
  Future<Result<void>> resendRegistrationCode(String email);

  /// Password reset: we send a code to the email, then confirm it with the new password.
  /// Works for customer and technician. [requestPasswordReset] returns an [OtpChallenge] with the expiry.
  Future<Result<OtpChallenge>> requestPasswordReset(String email);
  Future<Result<void>> resetPassword({required String email, required String code, required String newPassword});

  /// Change password while signed in (technician or customer): requires the current password.
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword});

  /// Restores a saved session on app start. Returns null when there is no token or it has expired.
  Future<AppUser?> restoreSession();

  Future<void> logout();
}

abstract interface class RequestRepository {
  /// The enabled trades. They come from the admin (there is no fixed list in the app).
  Future<Result<List<String>>> activeServices();

  /// [contactPhone] is the number the technician will call, and it can be one of the customer's saved
  /// numbers or one typed at order time.
  Future<Result<ServiceRequest>> createRequest({
    required AppUser customer,
    required String serviceType,
    required String details,
    required String address,
    required String contactPhone,
  });
  Future<Result<List<ServiceRequest>>> customerRequests(String customerId);

  /// One request by id. The customer app falls back to this when a request is missing from the
  /// list it loaded, so a request that closed (refused, for example) still opens instead of
  /// showing "not found".
  Future<Result<ServiceRequest>> requestById(String requestId);
  Future<Result<List<ServiceRequest>>> technicianJobs(String technicianId);

  /// Technician: on the way / arrived / started the repair.
  Future<Result<ServiceRequest>> updateStatus(String requestId, RequestStatus status);

  /// Technician: the customer refused the repair after inspection. The visit fee is collected and the request closes.
  Future<Result<ServiceRequest>> declineRepair(String requestId);

  /// Technician: record the repair price after inspection; the customer approves or refuses.
  Future<Result<ServiceRequest>> quotePrice(String requestId, num quotedAmount, String? note);

  /// Customer: approve the repair price, and the technician starts the repair.
  Future<Result<ServiceRequest>> acceptQuote(String requestId);

  /// Customer: refuse the price after inspection. Only the visit fee is collected and the request closes.
  Future<Result<ServiceRequest>> refuseQuote(String requestId);

  /// Customer: confirm the same amount the technician says he collected.
  /// If it differs, the backend turns the request into an admin dispute.
  Future<Result<ServiceRequest>> confirmCollectedAmount(String requestId, num amount);

  /// Technician: finished the repair and recorded the amount he collected from the customer.
  /// Moves to the "waiting for customer confirmation" status.
  Future<Result<ServiceRequest>> finishJob(String requestId, num collectedAmount);

  /// Customer: rate the technician after the amount is confirmed. This is POST /api/requests/{id}/approve
  /// with {stars, comment}; it stores the rating and leaves the status alone, so it works on a closed
  /// request and on a price dispute. The server refuses it with 409 before the amount is confirmed and
  /// with 409 on a second rating.
  Future<Result<ServiceRequest>> rateRequest(String requestId, int stars, String comment);

  /// Customer: object to the amount (the request stays waiting for confirmation, and the admin sees the objection).
  Future<Result<ServiceRequest>> disputeAmount(String requestId);

  /// Customer: cancel the request before the technician moves.
  Future<Result<ServiceRequest>> cancelRequest(String requestId);
}

/// Admin settings: the visit fee, its rule, and the note shown to the customer.
abstract interface class SettingsRepository {
  Future<AppSettings> settings();
}

/// The technician data the customer sees.
abstract interface class TechnicianRepository {
  Future<Technician?> technician(String technicianId);
  Future<List<Technician>> techniciansByIds(Iterable<String> ids);

  /// The signed-in technician's own rating average, count and latest comments
  /// (GET /api/technician/summary).
  Future<Result<TechnicianRatings>> myRatings();
}

/// Account data: addresses, contact numbers, favourite technicians, and technician availability.
abstract interface class ProfileRepository {
  Future<List<UserAddress>> addresses(String userId);
  Future<UserAddress> addAddress(String userId, String label, String text);
  Future<void> removeAddress(String userId, String addressId);
  Future<Set<String>> savedTechnicianIds(String customerId);
  Future<void> toggleSavedTechnician(String customerId, String technicianId);
  Future<bool> isAvailable(String technicianId);
  Future<void> setAvailable(String technicianId, bool value);

  /// The customer edits his name and default address directly.
  Future<Result<AppUser>> updateProfile({required String fullName, required String defaultAddress});

  // ------------------------------------------------------- contact numbers
  /// All the customer's numbers. Only one of them is the default.
  Future<Result<List<ContactPhone>>> phones();
  Future<Result<List<ContactPhone>>> addPhone({required String phone, String label, bool isDefault = false});
  Future<Result<List<ContactPhone>>> updatePhone(String id, {required String phone, String label, bool isDefault = false});
  Future<Result<List<ContactPhone>>> deletePhone(String id);

  /// Change the email (the login identity): we send a code to the new email, then confirm it.
  Future<Result<OtpChallenge>> requestEmailChange(String newEmail);
  Future<Result<AppUser>> verifyEmailChange(String newEmail, String code);
}
