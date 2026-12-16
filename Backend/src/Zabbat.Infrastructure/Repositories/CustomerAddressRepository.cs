using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class CustomerAddressRepository : ICustomerAddressRepository
{
    private readonly AppDbContext _db;

    public CustomerAddressRepository(AppDbContext db) => _db = db;

    public Task<List<CustomerAddress>> ListAsync(Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerAddresses
            .Where(a => a.CustomerProfileId == customerProfileId)
            .OrderBy(a => a.CreatedAt)
            .ToListAsync(ct);

    public Task<CustomerAddress?> GetAsync(Guid customerProfileId, Guid id, CancellationToken ct = default) =>
        _db.CustomerAddresses.FirstOrDefaultAsync(a => a.Id == id && a.CustomerProfileId == customerProfileId, ct);

    public Task<bool> ExistsForAnotherCustomerAsync(Guid id, Guid customerProfileId, CancellationToken ct = default) =>
        _db.CustomerAddresses.AnyAsync(a => a.Id == id && a.CustomerProfileId != customerProfileId, ct);

    public async Task AddAsync(CustomerAddress entity, CancellationToken ct = default) =>
        await _db.CustomerAddresses.AddAsync(entity, ct);

    public void Remove(CustomerAddress entity) => _db.CustomerAddresses.Remove(entity);
}
