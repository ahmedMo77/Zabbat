using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Enums;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/technician")]
[Authorize(Roles = AppRoles.Technician)]
public class TechnicianController : ControllerBase
{
    private readonly ITechnicianJobService _jobs;
    private readonly IRequestQueryService _requests;
    private readonly ITechnicianQueryService _queries;
    private readonly ITechnicianSummaryService _summary;
    private readonly ITechnicianManagementService _management;

    public TechnicianController(
        ITechnicianJobService jobs,
        IRequestQueryService requests,
        ITechnicianQueryService queries,
        ITechnicianSummaryService summary,
        ITechnicianManagementService management)
    {
        _jobs = jobs;
        _requests = requests;
        _queries = queries;
        _summary = summary;
        _management = management;
    }

    /// <summary>The current technician's jobs</summary>
    [HttpGet("jobs")]
    /// <remarks>
    /// The default shape stays an array. With paged=true it returns a page: { items, total, page, pageSize, totalPages }.
    /// </remarks>
    public async Task<ActionResult> Jobs(
        [FromQuery] RequestStatus? status,
        [FromQuery] bool paged = false, [FromQuery] int page = 1, [FromQuery] int pageSize = 20,
        CancellationToken ct = default) =>
        paged
            ? Ok(await _jobs.ListMyJobsPagedAsync(status, page, pageSize, ct))
            : Ok(await _jobs.ListMyJobsAsync(status, ct));

    /// <summary>Job details</summary>
    [HttpGet("jobs/{id:guid}")]
    public async Task<ActionResult<RequestDetailsDto>> Job(Guid id, CancellationToken ct) =>
        Ok(await _requests.GetDetailsAsync(id, ct));

    /// <summary>I am on the way</summary>
    [HttpPost("jobs/{id:guid}/on-the-way")]
    public async Task<ActionResult<RequestDetailsDto>> OnTheWay(Guid id, CancellationToken ct) =>
        Ok(await _jobs.MarkOnTheWayAsync(id, ct));

    /// <summary>I arrived at the customer</summary>
    [HttpPost("jobs/{id:guid}/arrived")]
    public async Task<ActionResult<RequestDetailsDto>> Arrived(Guid id, CancellationToken ct) =>
        Ok(await _jobs.MarkArrivedAsync(id, ct));

    /// <summary>The customer agreed, start the repair</summary>
    [HttpPost("jobs/{id:guid}/start")]
    public async Task<ActionResult<RequestDetailsDto>> Start(Guid id, CancellationToken ct) =>
        Ok(await _jobs.StartWorkAsync(id, ct));

    /// <summary>Done; enter the amount collected from the customer</summary>
    [HttpPost("jobs/{id:guid}/complete")]
    public async Task<ActionResult<RequestDetailsDto>> Complete(Guid id, [FromBody] CompleteJobRequest request, CancellationToken ct) =>
        Ok(await _jobs.CompleteAsync(id, request, ct));

    /// <summary>The customer refused the repair (the visit fee is collected)</summary>
    [HttpPost("jobs/{id:guid}/refuse")]
    public async Task<ActionResult<RequestDetailsDto>> Refuse(Guid id, [FromBody] RefuseJobRequest request, CancellationToken ct) =>
        Ok(await _jobs.RefuseAsync(id, request, ct));

    /// <summary>Available / not available</summary>
    [HttpPut("availability")]
    public async Task<ActionResult<TechnicianDto>> SetAvailability([FromBody] SetAvailabilityRequest request, CancellationToken ct) =>
        Ok(await _management.SetAvailabilityAsync(request, ct));

    /// <summary>My work summary</summary>
    [HttpGet("summary")]
    public async Task<ActionResult<TechnicianSummaryDto>> GetSummary(CancellationToken ct) =>
        Ok(await _summary.GetMySummaryAsync(ct));

    /// <summary>The current technician's profile</summary>
    [HttpGet("me")]
    public async Task<ActionResult<TechnicianDto>> Me(CancellationToken ct) =>
        Ok(await _queries.GetCurrentAsync(ct));
}
