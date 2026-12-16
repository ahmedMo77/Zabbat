using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Services;

public class CustomerContext : ICustomerContext
{
    private readonly ICustomerRepository _customers;
    private readonly ICurrentUser _currentUser;

    public CustomerContext(ICustomerRepository customers, ICurrentUser currentUser)
    {
        _customers = customers;
        _currentUser = currentUser;
    }

    public async Task<CustomerProfile> RequireCurrentAsync(CancellationToken ct = default)
    {
        if (_currentUser.UserId is null) throw new UnauthorizedAppException();

        var customer = await _customers.GetByUserIdAsync(_currentUser.UserId.Value, ct)
                       ?? throw new ForbiddenAppException("الحساب ده مش حساب عميل.");

        if (customer.IsBlocked) throw new ForbiddenAppException("حسابك محظور. كلم دعم ظبط.");
        return customer;
    }
}
