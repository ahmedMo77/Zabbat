using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

public interface ICustomerProfileService
{
    Task<CustomerDto> GetCurrentAsync(CancellationToken ct = default);
    Task<CustomerDto> UpdateCurrentAsync(UpdateCustomerProfileRequest request, CancellationToken ct = default);
}
