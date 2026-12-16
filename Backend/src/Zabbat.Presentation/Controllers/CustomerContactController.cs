using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

/// <summary>
/// Changing the customer's email (the identity they sign in with) with an OTP code sent to the new email.
/// The name and address are in <see cref="CustomerProfileController"/>, and contact numbers in <see cref="CustomerPhonesController"/>.
/// </summary>
[ApiController]
[Route("api/customers/me")]
[Authorize(Roles = AppRoles.Customer)]
[EnableRateLimiting("auth")]
public class CustomerContactController : ControllerBase
{
    private readonly ICustomerContactChangeService _contact;

    public CustomerContactController(ICustomerContactChangeService contact) => _contact = contact;

    /// <summary>Request a code to change the email. During development the code is returned in the response.</summary>
    [HttpPost("email/change-request")]
    public async Task<ActionResult<OtpChallengeDto>> RequestEmailChange(
        [FromBody] RequestEmailChangeRequest request, CancellationToken ct) =>
        Ok(await _contact.RequestEmailChangeAsync(request, ct));

    /// <summary>Confirm the code and apply the new email.</summary>
    [HttpPost("email/change-verify")]
    public async Task<ActionResult<CustomerDto>> VerifyEmailChange(
        [FromBody] VerifyEmailChangeRequest request, CancellationToken ct) =>
        Ok(await _contact.VerifyEmailChangeAsync(request, ct));
}
