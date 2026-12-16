using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestAccessGuard : IRequestAccessGuard
{
    private readonly IServiceRequestRepository _requests;
    private readonly ICustomerRepository _customers;
    private readonly ITechnicianRepository _technicians;
    private readonly ITechnicianContext _technicianContext;
    private readonly ICurrentUser _currentUser;

    public RequestAccessGuard(
        IServiceRequestRepository requests,
        ICustomerRepository customers,
        ITechnicianRepository technicians,
        ITechnicianContext technicianContext,
        ICurrentUser currentUser)
    {
        _requests = requests;
        _customers = customers;
        _technicians = technicians;
        _technicianContext = technicianContext;
        _currentUser = currentUser;
    }

    public async Task<ServiceRequest> RequireAccessibleAsync(Guid id, CancellationToken ct = default)
    {
        var request = await _requests.GetByIdWithDetailsAsync(id, ct)
                      ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (_currentUser.IsInRole(AppRoles.Admin)) return request;

        if (_currentUser.UserId is not null)
        {
            if (_currentUser.IsInRole(AppRoles.Customer))
            {
                var customer = await _customers.GetByUserIdAsync(_currentUser.UserId.Value, ct);

                if (customer is not null && customer.IsBlocked)
                    throw new ForbiddenAppException("حسابك محظور. كلم دعم ظبط.");

                if (customer is not null && request.CustomerProfileId == customer.Id) return request;
            }

            if (_currentUser.IsInRole(AppRoles.Technician))
            {
                var technician = await _technicians.GetByUserIdAsync(_currentUser.UserId.Value, ct);

                if (technician is not null && technician.IsSuspended)
                    throw new ForbiddenAppException("حسابك موقوف. كلم دعم ظبط.");

                if (technician is not null && request.TechnicianProfileId == technician.Id) return request;
            }
        }

        throw new ForbiddenAppException("مش مسموح لك تشوف الطلب ده.");
    }

    public async Task<ServiceRequest> RequireAssignedJobAsync(Guid id, CancellationToken ct = default)
    {
        var technician = await _technicianContext.RequireCurrentAsync(ct);
        var request = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (request.TechnicianProfileId != technician.Id)
            throw new ForbiddenAppException("الطلب ده مش متعيّن لك.");

        return request;
    }
}
