using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Settings.DTOs;
using Zabbat.Application.Features.Settings.Interfaces;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/settings")]
[AllowAnonymous]
public class SettingsController : ControllerBase
{
    private readonly ISettingsQueryService _settings;

    public SettingsController(ISettingsQueryService settings) => _settings = settings;

    /// <summary>The visit fee and how it is calculated, as shown to the customer</summary>
    [HttpGet]
    public async Task<ActionResult<PublicSettingsDto>> Get(CancellationToken ct) =>
        Ok(await _settings.GetPublicAsync(ct));
}
