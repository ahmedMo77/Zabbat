using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Mappings;

public static class CustomerMappings
{
    public static CustomerDto ToDto(this CustomerProfile customer, int requestsCount) => new(
        customer.Id,
        customer.UserId,
        customer.FullName,
        customer.Email,
        customer.DefaultPhone(),
        customer.NationalId,
        customer.DefaultAddress,
        customer.IsBlocked,
        customer.BlockReason,
        requestsCount,
        customer.CreatedAt);

    public static CustomerPhoneDto ToDto(this CustomerPhone phone) => new(
        phone.Id,
        phone.Phone,
        phone.Label,
        phone.IsDefault,
        phone.CreatedAt);
}
