using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>The addresses the customer saved to reuse on a request. Always the caller's own.</summary>
public interface ICustomerAddressService
{
    Task<IReadOnlyList<CustomerAddressDto>> ListAsync(CancellationToken ct = default);
    Task<CustomerAddressDto> AddAsync(AddCustomerAddressRequest request, CancellationToken ct = default);
    Task DeleteAsync(Guid id, CancellationToken ct = default);
}
