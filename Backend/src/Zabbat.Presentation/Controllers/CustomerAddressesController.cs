using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

/// <summary>The addresses the customer saved to reuse on a request. Always the caller's own list.</summary>
[ApiController]
[Route("api/customers/me/addresses")]
[Authorize(Roles = AppRoles.Customer)]
public class CustomerAddressesController : ControllerBase
{
    private readonly ICustomerAddressService _addresses;

    public CustomerAddressesController(ICustomerAddressService addresses) => _addresses = addresses;

    /// <summary>The saved addresses, oldest first</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<CustomerAddressDto>>> List(CancellationToken ct) =>
        Ok(await _addresses.ListAsync(ct));

    /// <summary>Save a new address: { label, text }</summary>
    [HttpPost]
    public async Task<ActionResult<CustomerAddressDto>> Add([FromBody] AddCustomerAddressRequest request, CancellationToken ct)
    {
        var created = await _addresses.AddAsync(request, ct);
        return StatusCode(StatusCodes.Status201Created, created);
    }

    /// <summary>Delete a saved address. Somebody else's id is a 404; an id that is not there is a no-op.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await _addresses.DeleteAsync(id, ct);
        return NoContent();
    }
}
