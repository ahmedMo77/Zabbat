using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Services;

/// <summary>
/// The technicians a customer saved. Rules: the list is always the caller's own, saving the same technician twice is
/// a no-op, and deleting one that is not saved is a no-op. A technician that does not exist is a 404; an id that is
/// not even an id is a 400.
/// </summary>
public class CustomerSavedTechnicianService : ICustomerSavedTechnicianService
{
    private readonly ICustomerContext _context;
    private readonly ICustomerSavedTechnicianRepository _saved;
    private readonly ITechnicianRepository _technicians;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerSavedTechnicianService(
        ICustomerContext context,
        ICustomerSavedTechnicianRepository saved,
        ITechnicianRepository technicians,
        IUnitOfWork unitOfWork)
    {
        _context = context;
        _saved = saved;
        _technicians = technicians;
        _unitOfWork = unitOfWork;
    }

    public async Task<IReadOnlyList<Guid>> ListAsync(CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        return await _saved.ListTechnicianIdsAsync(customer.Id, ct);
    }

    public async Task SaveAsync(string technicianId, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var technician = await RequireTechnicianAsync(technicianId, ct);

        if (await _saved.ExistsAsync(customer.Id, technician.Id, ct))
            return;

        await _saved.AddAsync(new CustomerSavedTechnician
        {
            CustomerProfileId = customer.Id,
            TechnicianProfileId = technician.Id
        }, ct);

        await _unitOfWork.SaveChangesAsync(ct);
    }

    public async Task DeleteAsync(string technicianId, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var technician = await RequireTechnicianAsync(technicianId, ct);

        // Idempotent: removing something that is not in the list is a no-op
        if (await _saved.RemoveAsync(customer.Id, technician.Id, ct))
            await _unitOfWork.SaveChangesAsync(ct);
    }

    private async Task<Domain.Entities.TechnicianProfile> RequireTechnicianAsync(string technicianId, CancellationToken ct)
    {
        if (!Guid.TryParse((technicianId ?? string.Empty).Trim(), out var id) || id == Guid.Empty)
            throw new ValidationAppException("رقم الفني مش صحيح.");

        return await _technicians.GetByIdAsync(id, ct)
               ?? throw new NotFoundAppException("الفني مش موجود.");
    }
}
