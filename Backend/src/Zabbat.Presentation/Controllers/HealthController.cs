using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Diagnostics.HealthChecks;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/health")]
[AllowAnonymous]
public class HealthController : ControllerBase
{
    private readonly HealthCheckService _health;

    public HealthController(HealthCheckService health) => _health = health;

    /// <summary>Checks that the server is up and the database is reachable</summary>
    [HttpGet]
    public async Task<ActionResult<object>> Get(CancellationToken ct)
    {
        var report = await _health.CheckHealthAsync(ct);
        var healthy = report.Status == HealthStatus.Healthy;

        var checks = report.Entries.ToDictionary(
            e => e.Key,
            e => e.Value.Status.ToString());

        var payload = new
        {
            status = healthy ? "ok" : "unhealthy",
            service = "Zabbat API",
            time = DateTime.UtcNow,
            checks
        };

        return healthy ? Ok(payload) : StatusCode(503, payload);
    }
}
