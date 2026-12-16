using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

public interface ICustomerManagementService
{
    Task<CustomerDto> BlockAsync(Guid id, BlockCustomerRequest request, CancellationToken ct = default);
    Task<CustomerDto> UnblockAsync(Guid id, CancellationToken ct = default);
}
