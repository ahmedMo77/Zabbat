namespace Zabbat.Application.Features.Customers.DTOs;

public record CustomerDto(
    Guid Id,
    Guid UserId,
    string FullName,
    string Email,
    string? Phone,
    string? NationalId,
    string? DefaultAddress,
    bool IsBlocked,
    string? BlockReason,
    int RequestsCount,
    DateTime CreatedAt);

public record BlockCustomerRequest(string? Reason);

public record UpdateCustomerProfileRequest(string FullName, string? DefaultAddress);

/// <summary>The response to an OTP request. The code is returned only during development (Otp:ReturnInResponse).</summary>
public record OtpChallengeDto(int ExpiresInMinutes, string? Code);

public record RequestEmailChangeRequest(string NewEmail);

public record VerifyEmailChangeRequest(string NewEmail, string Code);

// ===== Customer contact numbers =====

public record CustomerPhoneDto(Guid Id, string Phone, string? Label, bool IsDefault, DateTime CreatedAt);

public record AddCustomerPhoneRequest(string Phone, string? Label = null, bool IsDefault = false);

public record UpdateCustomerPhoneRequest(string Phone, string? Label = null, bool IsDefault = false);
