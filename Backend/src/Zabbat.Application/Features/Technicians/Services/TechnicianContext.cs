using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Technicians.Services;

public class TechnicianContext : ITechnicianContext
{
    private readonly ITechnicianRepository _technicians;
    private readonly ICurrentUser _currentUser;

    public TechnicianContext(ITechnicianRepository technicians, ICurrentUser currentUser)
    {
        _technicians = technicians;
        _currentUser = currentUser;
    }

    public async Task<TechnicianProfile> RequireCurrentAsync(CancellationToken ct = default)
    {
        if (_currentUser.UserId is null) throw new UnauthorizedAppException();

        var technician = await _technicians.GetByUserIdAsync(_currentUser.UserId.Value, ct)
                         ?? throw new ForbiddenAppException("الحساب ده مش حساب فني.");

        if (technician.IsSuspended) throw new ForbiddenAppException("حسابك موقوف. كلم دعم ظبط.");
        return technician;
    }
}
