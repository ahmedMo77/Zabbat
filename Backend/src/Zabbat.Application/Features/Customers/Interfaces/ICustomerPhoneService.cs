using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>The customer's contact numbers: list, add, edit and delete, with only one default number.</summary>
public interface ICustomerPhoneService
{
    Task<IReadOnlyList<CustomerPhoneDto>> ListAsync(CancellationToken ct = default);
    Task<IReadOnlyList<CustomerPhoneDto>> AddAsync(AddCustomerPhoneRequest request, CancellationToken ct = default);
    Task<IReadOnlyList<CustomerPhoneDto>> UpdateAsync(Guid id, UpdateCustomerPhoneRequest request, CancellationToken ct = default);
    Task<IReadOnlyList<CustomerPhoneDto>> DeleteAsync(Guid id, CancellationToken ct = default);
}
