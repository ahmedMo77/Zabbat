using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Technicians.Mappings;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Technicians.Services;

public class TechnicianManagementService : ITechnicianManagementService
{
    private readonly ITechnicianRepository _technicians;
    private readonly ITechnicianContext _context;
    private readonly ITradeRepository _trades;
    private readonly IIdentityService _identity;
    private readonly IUnitOfWork _unitOfWork;

    public TechnicianManagementService(
        ITechnicianRepository technicians,
        ITechnicianContext context,
        ITradeRepository trades,
        IIdentityService identity,
        IUnitOfWork unitOfWork)
    {
        _technicians = technicians;
        _context = context;
        _trades = trades;
        _identity = identity;
        _unitOfWork = unitOfWork;
    }

    public async Task<CreateTechnicianResponse> CreateAsync(CreateTechnicianRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length < 3)
            throw new ValidationAppException("اكتب اسم الفني بالكامل.");

        if (string.IsNullOrWhiteSpace(request.Email) || !request.Email.Contains('@'))
            throw new ValidationAppException("إيميل الفني مش صحيح.");

        var phone = PhoneNumber.Normalize(request.Phone);
        if (!PhoneNumber.IsValid(phone))
            throw new ValidationAppException("رقم موبايل الفني مش صحيح.");

        if (request.TradeIds is null || request.TradeIds.Count == 0)
            throw new ValidationAppException("اختار صنعة واحدة على الأقل للفني.");

        var trades = new List<Trade>();
        foreach (var tradeId in request.TradeIds.Distinct())
        {
            var trade = await _trades.GetByIdAsync(tradeId, ct) ?? throw new NotFoundAppException("فيه صنعة مش موجودة.");
            if (!trade.IsActive) throw new ValidationAppException("الصنعة " + trade.Name + " موقوفة.");
            trades.Add(trade);
        }

        var password = PasswordGenerator.Generate();
        var email = request.Email.Trim().ToLowerInvariant();

        var created = await _identity.CreateUserAsync(
            new CreateIdentityUserInput(email, phone, password, request.FullName.Trim(), AppRoles.Technician, true), ct);

        if (!created.Succeeded || created.UserId is null)
            throw new ConflictAppException(created.Error ?? "Could not create the technician's account.");

        var profile = new TechnicianProfile
        {
            UserId = created.UserId.Value,
            FullName = request.FullName.Trim(),
            Email = email,
            Phone = phone,
            NationalId = request.NationalId?.Trim(),
            IsAvailable = true
        };

        foreach (var trade in trades)
            profile.Trades.Add(new TechnicianTrade { TradeId = trade.Id });

        await _technicians.AddAsync(profile, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _technicians.GetByIdAsync(profile.Id, ct) ?? profile;
        return new CreateTechnicianResponse(saved.ToDto(), password);
    }

    public async Task<TechnicianDto> SuspendAsync(Guid id, SuspendTechnicianRequest request, CancellationToken ct = default)
    {
        var tech = await _technicians.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الفني مش موجود.");

        tech.IsSuspended = true;
        tech.SuspensionReason = request.Reason?.Trim();
        _technicians.Update(tech);
        await _unitOfWork.SaveChangesAsync(ct);
        return tech.ToDto();
    }

    public async Task<TechnicianDto> ActivateAsync(Guid id, CancellationToken ct = default)
    {
        var tech = await _technicians.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الفني مش موجود.");

        tech.IsSuspended = false;
        tech.SuspensionReason = null;
        _technicians.Update(tech);
        await _unitOfWork.SaveChangesAsync(ct);
        return tech.ToDto();
    }

    public async Task<TechnicianDto> SetAvailabilityAsync(SetAvailabilityRequest request, CancellationToken ct = default)
    {
        var tech = await _context.RequireCurrentAsync(ct);

        tech.IsAvailable = request.IsAvailable;
        _technicians.Update(tech);
        await _unitOfWork.SaveChangesAsync(ct);
        return tech.ToDto();
    }
}
