using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>
/// Changing the customer's email - the identity they sign in with - so it is confirmed by an OTP code sent to the new email.
/// The name and address have <see cref="ICustomerProfileService"/>, and contact numbers have <see cref="ICustomerPhoneService"/>.
/// </summary>
public interface ICustomerContactChangeService
{
    Task<OtpChallengeDto> RequestEmailChangeAsync(RequestEmailChangeRequest request, CancellationToken ct = default);
    Task<CustomerDto> VerifyEmailChangeAsync(VerifyEmailChangeRequest request, CancellationToken ct = default);
}
