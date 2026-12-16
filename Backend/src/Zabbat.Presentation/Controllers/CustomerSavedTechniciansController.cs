using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

/// <summary>
/// The technicians the customer saved to their own list. Same shape as the contact numbers: the list is the caller's
/// own, saving is idempotent, and deleting is idempotent.
/// </summary>
[ApiController]
[Route("api/customers/me/saved-technicians")]
[Authorize(Roles = AppRoles.Customer)]
public class CustomerSavedTechniciansController : ControllerBase
{
    private readonly ICustomerSavedTechnicianService _saved;

    public CustomerSavedTechniciansController(ICustomerSavedTechnicianService saved) => _saved = saved;

    /// <summary>The saved technician ids, oldest first</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<Guid>>> List(CancellationToken ct) =>
        Ok(await _saved.ListAsync(ct));

    /// <summary>Save a technician. Saving the same one twice changes nothing.</summary>
    [HttpPost("{technicianId}")]
    public async Task<IActionResult> Save(string technicianId, CancellationToken ct)
    {
        await _saved.SaveAsync(technicianId, ct);
        return NoContent();
    }

    /// <summary>Remove a saved technician. Removing one that is not saved changes nothing.</summary>
    [HttpDelete("{technicianId}")]
    public async Task<IActionResult> Delete(string technicianId, CancellationToken ct)
    {
        await _saved.DeleteAsync(technicianId, ct);
        return NoContent();
    }
}
