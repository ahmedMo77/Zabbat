using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Settings.DTOs;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/settings")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminSettingsController : ControllerBase
{
    private readonly ISettingsQueryService _queries;
    private readonly ISettingsManagementService _management;

    public AdminSettingsController(ISettingsQueryService queries, ISettingsManagementService management)
    {
        _queries = queries;
        _management = management;
    }

    /// <summary>Platform settings</summary>
    [HttpGet]
    public async Task<ActionResult<AdminSettingsDto>> Get(CancellationToken ct) =>
        Ok(await _queries.GetAdminAsync(ct));

    /// <summary>Edit the visit fee and how it is calculated</summary>
    [HttpPut]
    public async Task<ActionResult<AdminSettingsDto>> Update([FromBody] UpdateSettingsRequest request, CancellationToken ct) =>
        Ok(await _management.UpdateAsync(request, ct));

    /// <summary>The visit fee: a fixed amount or per trade (admin only; the technician has no write path)</summary>
    [HttpGet("visit-fee")]
    public async Task<ActionResult<VisitFeeSettingsDto>> GetVisitFee(CancellationToken ct) =>
        Ok(await _management.GetVisitFeeAsync(ct));

    /// <summary>Edit the visit fee: mode = fixed | perTrade</summary>
    [HttpPut("visit-fee")]
    public async Task<ActionResult<VisitFeeSettingsDto>> UpdateVisitFee([FromBody] UpdateVisitFeeSettingsRequest request, CancellationToken ct) =>
        Ok(await _management.UpdateVisitFeeAsync(request, ct));
}
