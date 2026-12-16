namespace Zabbat.Application.Abstractions.Persistence;

public interface IUnitOfWork
{
    Task<int> SaveChangesAsync(CancellationToken ct = default);

    /// <summary>
    /// Runs a set of changes in one transaction: if any step throws, all of it is rolled back.
    /// Used when a change has to touch two tables together (for example Identity + CustomerProfile).
    /// </summary>
    Task ExecuteInTransactionAsync(Func<CancellationToken, Task> action, CancellationToken ct = default);
}
