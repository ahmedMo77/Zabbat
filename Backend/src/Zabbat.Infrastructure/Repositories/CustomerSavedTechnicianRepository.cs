using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class CustomerSavedTechnicianRepository : ICustomerSavedTechnicianRepository
{
    private readonly AppDbContext _db;

    public CustomerSavedTechnicianRepository(AppDbContext db) => _db = db;

    public Task<List<Guid>> ListTechnicianIdsAsync(Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerSavedTechnicians
            .Where(x => x.CustomerProfileId == customerProfileId)
            .OrderBy(x => x.CreatedAt)
            .Select(x => x.TechnicianProfileId)
            .ToListAsync(ct);

    public Task<bool> ExistsAsync(Guid customerProfileId, Guid technicianProfileId, CancellationToken ct = default) =>
        _db.CustomerSavedTechnicians
            .AnyAsync(x => x.CustomerProfileId == customerProfileId && x.TechnicianProfileId == technicianProfileId, ct);

    public async Task AddAsync(CustomerSavedTechnician entity, CancellationToken ct = default) =>
        await _db.CustomerSavedTechnicians.AddAsync(entity, ct);

    public async Task<bool> RemoveAsync(Guid customerProfileId, Guid technicianProfileId, CancellationToken ct = default)
    {
        var entity = await _db.CustomerSavedTechnicians
            .FirstOrDefaultAsync(x => x.CustomerProfileId == customerProfileId && x.TechnicianProfileId == technicianProfileId, ct);

        if (entity is null) return false;

        _db.CustomerSavedTechnicians.Remove(entity);
        return true;
    }
}
