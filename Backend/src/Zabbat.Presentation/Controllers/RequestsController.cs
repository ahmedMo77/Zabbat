using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/requests")]
[Authorize]
public class RequestsController : ControllerBase
{
    private readonly IRequestQueryService _queries;

    public RequestsController(IRequestQueryService queries) => _queries = queries;

    /// <summary>Request details (for its owner customer, the assigned technician, or an admin)</summary>
    [HttpGet("{id:guid}")]
    public async Task<ActionResult<RequestDetailsDto>> Get(Guid id, CancellationToken ct) =>
        Ok(await _queries.GetDetailsAsync(id, ct));
}
