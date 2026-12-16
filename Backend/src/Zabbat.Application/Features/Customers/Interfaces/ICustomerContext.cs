using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>Loads the customer profile of the current request's owner and confirms they are not blocked.</summary>
public interface ICustomerContext
{
    Task<CustomerProfile> RequireCurrentAsync(CancellationToken ct = default);
}
