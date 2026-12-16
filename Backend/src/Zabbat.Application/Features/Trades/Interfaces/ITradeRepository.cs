using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Trades.Interfaces;

public interface ITradeRepository
{
    Task<List<Trade>> ListAsync(bool onlyActive, CancellationToken ct = default);
    Task<Trade?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<bool> NameExistsAsync(string name, Guid? excludeId = null, CancellationToken ct = default);
    Task AddAsync(Trade trade, CancellationToken ct = default);
    void Update(Trade trade);
}
