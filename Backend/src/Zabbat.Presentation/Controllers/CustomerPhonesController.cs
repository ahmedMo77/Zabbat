using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

/// <summary>
/// The customer's contact numbers. More than one, only one is the default, and every operation returns the whole list.
/// </summary>
[ApiController]
[Route("api/customers/me/phones")]
[Authorize(Roles = AppRoles.Customer)]
public class CustomerPhonesController : ControllerBase
{
    private readonly ICustomerPhoneService _phones;

    public CustomerPhonesController(ICustomerPhoneService phones) => _phones = phones;

    /// <summary>The contact numbers list</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<CustomerPhoneDto>>> List(CancellationToken ct) =>
        Ok(await _phones.ListAsync(ct));

    /// <summary>Add a number. The first number becomes the default automatically.</summary>
    [HttpPost]
    public async Task<ActionResult<IReadOnlyList<CustomerPhoneDto>>> Add(
        [FromBody] AddCustomerPhoneRequest request, CancellationToken ct) =>
        Ok(await _phones.AddAsync(request, ct));

    /// <summary>Edit a number or make it the default</summary>
    [HttpPut("{id:guid}")]
    public async Task<ActionResult<IReadOnlyList<CustomerPhoneDto>>> Update(
        Guid id, [FromBody] UpdateCustomerPhoneRequest request, CancellationToken ct) =>
        Ok(await _phones.UpdateAsync(id, request, ct));

    /// <summary>Delete a number. If it was the default, the oldest remaining number becomes the default.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<ActionResult<IReadOnlyList<CustomerPhoneDto>>> Delete(Guid id, CancellationToken ct) =>
        Ok(await _phones.DeleteAsync(id, ct));
}
