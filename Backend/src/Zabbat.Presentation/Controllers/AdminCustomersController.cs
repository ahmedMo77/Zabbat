using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.AdminSecurity.DTOs;
using Zabbat.Application.Features.AdminSecurity.Interfaces;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/customers")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminCustomersController : ControllerBase
{
    private readonly ICustomerQueryService _queries;
    private readonly ICustomerManagementService _management;
    private readonly IAdminPasswordResetService _passwordReset;

    public AdminCustomersController(
        ICustomerQueryService queries,
        ICustomerManagementService management,
        IAdminPasswordResetService passwordReset)
    {
        _queries = queries;
        _management = management;
        _passwordReset = passwordReset;
    }

    /// <summary>The customers list</summary>
    [HttpGet]
    /// <remarks>
    /// The default shape stays an array. With paged=true it returns a page: { items, total, page, pageSize, totalPages }.
    /// </remarks>
    public async Task<ActionResult> GetAll(
        [FromQuery] string? search, [FromQuery] bool? isBlocked,
        [FromQuery] bool paged = false, [FromQuery] int page = 1, [FromQuery] int pageSize = 20,
        CancellationToken ct = default) =>
        paged
            ? Ok(await _queries.ListPagedAsync(search, isBlocked, page, pageSize, ct))
            : Ok(await _queries.ListAsync(search, isBlocked, ct));

    /// <summary>Block a customer</summary>
    [HttpPost("{id:guid}/block")]
    public async Task<ActionResult<CustomerDto>> Block(Guid id, [FromBody] BlockCustomerRequest request, CancellationToken ct) =>
        Ok(await _management.BlockAsync(id, request, ct));

    /// <summary>Set a new temporary password for the customer. It is returned once, to pass on to the customer.</summary>
    [HttpPost("{id:guid}/reset-password")]
    public async Task<ActionResult<AdminPasswordResetResponse>> ResetPassword(Guid id, CancellationToken ct) =>
        Ok(await _passwordReset.ResetCustomerAsync(id, ct));

    /// <summary>Unblock</summary>
    [HttpPost("{id:guid}/unblock")]
    public async Task<ActionResult<CustomerDto>> Unblock(Guid id, CancellationToken ct) =>
        Ok(await _management.UnblockAsync(id, ct));
}
