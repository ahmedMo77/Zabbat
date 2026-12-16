using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/customers/me")]
[Authorize(Roles = AppRoles.Customer)]
public class CustomerProfileController : ControllerBase
{
    private readonly ICustomerProfileService _profile;

    public CustomerProfileController(ICustomerProfileService profile) => _profile = profile;

    /// <summary>The current customer's profile</summary>
    [HttpGet]
    public async Task<ActionResult<CustomerDto>> Get(CancellationToken ct) =>
        Ok(await _profile.GetCurrentAsync(ct));

    /// <summary>Edit the customer's data</summary>
    [HttpPut]
    public async Task<ActionResult<CustomerDto>> Update([FromBody] UpdateCustomerProfileRequest request, CancellationToken ct) =>
        Ok(await _profile.UpdateCurrentAsync(request, ct));
}
