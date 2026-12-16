using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Trades.DTOs;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/trades")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminTradesController : ControllerBase
{
    private readonly ITradeQueryService _queries;
    private readonly ITradeManagementService _management;

    public AdminTradesController(ITradeQueryService queries, ITradeManagementService management)
    {
        _queries = queries;
        _management = management;
    }

    /// <summary>All trades, including suspended ones</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<TradeDto>>> GetAll(CancellationToken ct) =>
        Ok(await _queries.ListAsync(false, ct));

    /// <summary>Add a new trade</summary>
    [HttpPost]
    public async Task<ActionResult<TradeDto>> Create([FromBody] CreateTradeRequest request, CancellationToken ct)
    {
        var created = await _management.CreateAsync(request, ct);
        return Created($"/api/admin/trades/{created.Id}", created);
    }

    /// <summary>Edit a trade or suspend it</summary>
    [HttpPut("{id:guid}")]
    public async Task<ActionResult<TradeDto>> Update(Guid id, [FromBody] UpdateTradeRequest request, CancellationToken ct) =>
        Ok(await _management.UpdateAsync(id, request, ct));
}
