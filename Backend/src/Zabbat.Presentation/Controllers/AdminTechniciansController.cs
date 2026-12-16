using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.AdminSecurity.DTOs;
using Zabbat.Application.Features.AdminSecurity.Interfaces;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/technicians")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminTechniciansController : ControllerBase
{
    private readonly ITechnicianQueryService _queries;
    private readonly ITechnicianManagementService _management;
    private readonly IAdminPasswordResetService _passwordReset;

    public AdminTechniciansController(
        ITechnicianQueryService queries,
        ITechnicianManagementService management,
        IAdminPasswordResetService passwordReset)
    {
        _queries = queries;
        _management = management;
        _passwordReset = passwordReset;
    }

    /// <summary>The technicians list with their ratings and trades</summary>
    [HttpGet]
    /// <remarks>
    /// The default shape stays an array. With paged=true it returns a page: { items, total, page, pageSize, totalPages }.
    /// </remarks>
    public async Task<ActionResult> GetAll(
        [FromQuery] string? search, [FromQuery] Guid? tradeId, [FromQuery] bool? isSuspended,
        [FromQuery] bool paged = false, [FromQuery] int page = 1, [FromQuery] int pageSize = 20,
        CancellationToken ct = default) =>
        paged
            ? Ok(await _queries.ListPagedAsync(search, tradeId, isSuspended, page, pageSize, ct))
            : Ok(await _queries.ListAsync(search, tradeId, isSuspended, ct));

    /// <summary>Create a technician account. Returns the generated password once.</summary>
    [HttpPost]
    public async Task<ActionResult<CreateTechnicianResponse>> Create([FromBody] CreateTechnicianRequest request, CancellationToken ct)
    {
        var created = await _management.CreateAsync(request, ct);
        return Created($"/api/admin/technicians/{created.Technician.Id}", created);
    }

    /// <summary>Technician profile</summary>
    [HttpGet("{id:guid}")]
    public async Task<ActionResult<TechnicianDto>> Get(Guid id, CancellationToken ct) =>
        Ok(await _queries.GetAsync(id, ct));

    /// <summary>Suspend a technician (cannot sign in)</summary>
    [HttpPost("{id:guid}/suspend")]
    public async Task<ActionResult<TechnicianDto>> Suspend(Guid id, [FromBody] SuspendTechnicianRequest request, CancellationToken ct) =>
        Ok(await _management.SuspendAsync(id, request, ct));

    /// <summary>Set a new temporary password for the technician. It is returned once, to pass on to the technician.</summary>
    [HttpPost("{id:guid}/reset-password")]
    public async Task<ActionResult<AdminPasswordResetResponse>> ResetPassword(Guid id, CancellationToken ct) =>
        Ok(await _passwordReset.ResetTechnicianAsync(id, ct));

    /// <summary>Return the technician to work</summary>
    [HttpPost("{id:guid}/activate")]
    public async Task<ActionResult<TechnicianDto>> Activate(Guid id, CancellationToken ct) =>
        Ok(await _management.ActivateAsync(id, ct));
}
