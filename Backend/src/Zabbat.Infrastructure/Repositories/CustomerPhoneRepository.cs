using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class CustomerPhoneRepository : ICustomerPhoneRepository
{
    private readonly AppDbContext _db;

    public CustomerPhoneRepository(AppDbContext db) => _db = db;

    public Task<List<CustomerPhone>> ListAsync(Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerPhones
            .Where(p => p.CustomerProfileId == customerProfileId)
            .OrderByDescending(p => p.IsDefault)
            .ThenBy(p => p.CreatedAt)
            .ToListAsync(ct);

    public Task<CustomerPhone?> GetByIdAsync(Guid customerProfileId, Guid id, CancellationToken ct = default) =>
        _db.CustomerPhones.FirstOrDefaultAsync(p => p.Id == id && p.CustomerProfileId == customerProfileId, ct);

    public Task<CustomerPhone?> FindByNumberAsync(Guid customerProfileId, string phone, CancellationToken ct = default) =>
        _db.CustomerPhones.FirstOrDefaultAsync(p => p.CustomerProfileId == customerProfileId && p.Phone == phone, ct);

    public Task<string?> GetDefaultNumberAsync(Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerPhones
            .Where(p => p.CustomerProfileId == customerProfileId)
            .OrderByDescending(p => p.IsDefault)
            .ThenBy(p => p.CreatedAt)
            .Select(p => p.Phone)
            .FirstOrDefaultAsync(ct);

    public Task<int> CountAsync(Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerPhones.CountAsync(p => p.CustomerProfileId == customerProfileId, ct);

    public async Task AddAsync(CustomerPhone phone, CancellationToken ct = default) =>
        await _db.CustomerPhones.AddAsync(phone, ct);

    public void Update(CustomerPhone phone) => _db.CustomerPhones.Update(phone);

    public void Remove(CustomerPhone phone) => _db.CustomerPhones.Remove(phone);
}
