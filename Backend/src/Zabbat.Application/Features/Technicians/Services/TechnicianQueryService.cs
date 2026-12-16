using Zabbat.Application.Common.Models;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Technicians.Mappings;

namespace Zabbat.Application.Features.Technicians.Services;

public class TechnicianQueryService : ITechnicianQueryService
{
    private readonly ITechnicianRepository _technicians;
    private readonly ITechnicianContext _context;

    public TechnicianQueryService(ITechnicianRepository technicians, ITechnicianContext context)
    {
        _technicians = technicians;
        _context = context;
    }

    public async Task<IReadOnlyList<TechnicianDto>> ListAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default)
    {
        var list = await _technicians.ListAsync(search, tradeId, isSuspended, ct);
        return list.Select(t => t.ToDto()).ToList();
    }

    public async Task<PageDto<TechnicianDto>> ListPagedAsync(string? search, Guid? tradeId, bool? isSuspended, int page, int pageSize, CancellationToken ct = default)
    {
        var safePageSize = pageSize <= 0 ? 20 : Math.Min(pageSize, 200);
        var safePage = page <= 0 ? 1 : page;
        var skip = (safePage - 1) * safePageSize;

        var list = await _technicians.ListPagedAsync(search, tradeId, isSuspended, skip, safePageSize, ct);
        var total = await _technicians.CountFilteredAsync(search, tradeId, isSuspended, ct);

        return PageDto<TechnicianDto>.Create(list.Select(t => t.ToDto()).ToList(), total, safePage, safePageSize);
    }

    public async Task<TechnicianDto> GetAsync(Guid id, CancellationToken ct = default)
    {
        var tech = await _technicians.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الفني مش موجود.");
        return tech.ToDto();
    }

    public async Task<TechnicianDto> GetCurrentAsync(CancellationToken ct = default)
    {
        var tech = await _context.RequireCurrentAsync(ct);
        return tech.ToDto();
    }
}
