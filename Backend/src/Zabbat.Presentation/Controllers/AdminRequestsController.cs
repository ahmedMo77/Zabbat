using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Enums;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/admin/requests")]
[Authorize(Roles = AppRoles.Admin)]
public class AdminRequestsController : ControllerBase
{
    private readonly IRequestQueryService _queries;
    private readonly IRequestAssignmentService _assignment;
    private readonly IDisputeResolutionService _disputes;
    private readonly IAdminReconciliationService _reconciliation;

    public AdminRequestsController(
        IRequestQueryService queries,
        IRequestAssignmentService assignment,
        IDisputeResolutionService disputes,
        IAdminReconciliationService reconciliation)
    {
        _queries = queries;
        _assignment = assignment;
        _disputes = disputes;
        _reconciliation = reconciliation;
    }

    /// <summary>
    /// Requests with filtering by status, trade, technician, date range and search.
    /// status accepts one value or several separated by commas (example: PriceDisputed,QuoteRefused,Closed).
    /// With paged=true it returns a page that includes the total count, otherwise an array as before.
    /// </summary>
    [HttpGet]
    public async Task<ActionResult> GetAll(
        [FromQuery] string? status,
        [FromQuery] Guid? tradeId,
        [FromQuery] Guid? technicianId,
        [FromQuery] DateTime? from,
        [FromQuery] DateTime? to,
        [FromQuery] string? search,
        [FromQuery] int? skip,
        [FromQuery] int? take,
        [FromQuery] int? page,
        [FromQuery] int? pageSize,
        [FromQuery] bool? paged,
        CancellationToken ct)
    {
        var statuses = ParseStatuses(status);

        var size = pageSize ?? take ?? 50;
        if (size <= 0) size = 50;
        if (size > 200) size = 200;

        var offset = page.HasValue && page.Value > 0 ? (page.Value - 1) * size : skip ?? 0;

        var filter = new AdminRequestFilter(
            statuses.Count == 1 ? statuses[0] : null,
            tradeId,
            technicianId,
            from,
            to,
            search,
            offset,
            size,
            statuses.Count > 0 ? statuses : null);

        if (paged == true)
        {
            var result = await _queries.ListForAdminPagedAsync(filter, ct);
            Response.Headers["X-Total-Count"] = result.Total.ToString();
            return Ok(result);
        }

        var list = await _queries.ListForAdminAsync(filter, ct);
        var total = await _queries.ListForAdminPagedAsync(filter with { Skip = 0, Take = 1 }, ct);
        Response.Headers["X-Total-Count"] = total.Total.ToString();
        return Ok(list);
    }

    /// <summary>Assign a technician to the request</summary>
    [HttpPost("{id:guid}/assign")]
    public async Task<ActionResult<RequestDetailsDto>> Assign(Guid id, [FromBody] AssignRequestRequest request, CancellationToken ct) =>
        Ok(await _assignment.AssignAsync(id, request, ct));

    /// <summary>Resolve the amount dispute: resolution = upheld | adjusted</summary>
    [HttpPost("{id:guid}/resolve")]
    public async Task<ActionResult<RequestDetailsDto>> Resolve(Guid id, [FromBody] ResolveConflictRequest request, CancellationToken ct) =>
        Ok(await _reconciliation.ResolveAsync(id, request, ct));

    /// <summary>The legacy path for resolving a dispute (reopen / complete / refuse)</summary>
    [HttpPost("{id:guid}/resolve-dispute")]
    public async Task<ActionResult<RequestDetailsDto>> ResolveDispute(Guid id, [FromBody] ResolveDisputeRequest request, CancellationToken ct) =>
        Ok(await _disputes.ResolveAsync(id, request, ct));

    private static List<RequestStatus> ParseStatuses(string? raw)
    {
        var result = new List<RequestStatus>();

        if (string.IsNullOrWhiteSpace(raw)) return result;

        foreach (var part in raw.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries))
        {
            if (!Enum.TryParse<RequestStatus>(part, ignoreCase: true, out var parsed) || !Enum.IsDefined(parsed))
                throw new ValidationAppException($"حالة غير معروفة: {part}");

            if (!result.Contains(parsed)) result.Add(parsed);
        }

        return result;
    }
}
