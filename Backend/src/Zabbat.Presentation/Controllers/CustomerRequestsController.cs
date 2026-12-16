using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Enums;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/requests")]
[Authorize(Roles = AppRoles.Customer)]
public class CustomerRequestsController : ControllerBase
{
    private readonly IRequestCreationService _creation;
    private readonly IRequestQueryService _queries;
    private readonly IRequestCancellationService _cancellation;
    private readonly ICustomerApprovalService _approval;

    public CustomerRequestsController(
        IRequestCreationService creation,
        IRequestQueryService queries,
        IRequestCancellationService cancellation,
        ICustomerApprovalService approval)
    {
        _creation = creation;
        _queries = queries;
        _cancellation = cancellation;
        _approval = approval;
    }

    /// <summary>Create a new service request</summary>
    [HttpPost]
    public async Task<ActionResult<RequestDetailsDto>> Create([FromBody] CreateRequestRequest request, CancellationToken ct) =>
        Ok(await _creation.CreateAsync(request, ct));

    /// <summary>The current customer's requests</summary>
    [HttpGet("my")]
    /// <remarks>
    /// The default shape stays an array. With paged=true it returns a page: { items, total, page, pageSize, totalPages }.
    /// </remarks>
    public async Task<ActionResult> My(
        [FromQuery] RequestStatus? status,
        [FromQuery] bool paged = false, [FromQuery] int page = 1, [FromQuery] int pageSize = 20,
        CancellationToken ct = default) =>
        paged
            ? Ok(await _queries.ListMinePagedAsync(status, page, pageSize, ct))
            : Ok(await _queries.ListMineAsync(status, ct));

    /// <summary>Cancel the request (allowed until the technician moves)</summary>
    [HttpPost("{id:guid}/cancel")]
    public async Task<ActionResult<RequestDetailsDto>> Cancel(Guid id, [FromBody] CancelRequestRequest request, CancellationToken ct) =>
        Ok(await _cancellation.CancelAsync(id, request, ct));

    /// <summary>The customer confirms the amount the technician recorded</summary>
    [HttpPost("{id:guid}/confirm")]
    public async Task<ActionResult<RequestDetailsDto>> Confirm(Guid id, [FromBody] ConfirmAmountRequest request, CancellationToken ct) =>
        Ok(await _approval.ConfirmAsync(id, request, ct));

    /// <summary>Rate the technician (after confirming the amount)</summary>
    [HttpPost("{id:guid}/approve")]
    public async Task<ActionResult<RequestDetailsDto>> Approve(Guid id, [FromBody] ApproveRequestRequest request, CancellationToken ct) =>
        Ok(await _approval.ApproveAsync(id, request, ct));

    /// <summary>I have an objection to the amount</summary>
    [HttpPost("{id:guid}/dispute")]
    public async Task<ActionResult<RequestDetailsDto>> Dispute(Guid id, [FromBody] DisputeRequestRequest request, CancellationToken ct) =>
        Ok(await _approval.DisputeAsync(id, request, ct));
}
