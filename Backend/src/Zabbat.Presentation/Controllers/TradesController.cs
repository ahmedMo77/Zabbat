using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Trades.DTOs;
using Zabbat.Application.Features.Trades.Interfaces;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/trades")]
[AllowAnonymous]
public class TradesController : ControllerBase
{
    private readonly ITradeQueryService _trades;

    public TradesController(ITradeQueryService trades) => _trades = trades;

    /// <summary>The available trades (for the app)</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<TradeDto>>> Get(CancellationToken ct) =>
        Ok(await _trades.ListAsync(true, ct));
}
