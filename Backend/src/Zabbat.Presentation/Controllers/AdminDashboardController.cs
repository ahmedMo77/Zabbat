using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Dashboard.DTOs;
using Zabbat.Application.Features.Dashboard.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/dashboard")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminDashboardController : ControllerBase
{
    private readonly IDashboardService _dashboard;

    public AdminDashboardController(IDashboardService dashboard) => _dashboard = dashboard;

    /// <summary>Today's figures, an analysis range, charts, and the top technicians per trade</summary>
    [HttpGet]
    public async Task<ActionResult<DashboardSummaryDto>> Get(
        [FromQuery] DateTime? from, [FromQuery] DateTime? to, CancellationToken ct) =>
        Ok(await _dashboard.GetSummaryAsync(from, to, ct));
}
