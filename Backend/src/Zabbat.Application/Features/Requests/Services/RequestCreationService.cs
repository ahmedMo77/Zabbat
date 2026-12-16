using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestCreationService : IRequestCreationService
{
    private readonly ICustomerContext _customerContext;
    private readonly ICustomerPhoneRepository _phones;
    private readonly IServiceRequestRepository _requests;
    private readonly ITradeRepository _trades;
    private readonly IVisitFeeService _visitFees;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public RequestCreationService(
        ICustomerContext customerContext,
        ICustomerPhoneRepository phones,
        IServiceRequestRepository requests,
        ITradeRepository trades,
        IVisitFeeService visitFees,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _customerContext = customerContext;
        _phones = phones;
        _requests = requests;
        _trades = trades;
        _visitFees = visitFees;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    public async Task<RequestDetailsDto> CreateAsync(CreateRequestRequest request, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);

        var trade = await _trades.GetByIdAsync(request.TradeId, ct)
                    ?? throw new NotFoundAppException("الصنعة مش موجودة.");

        if (!trade.IsActive)
            throw new ValidationAppException("الصنعة دي موقوفة حاليًا.");

        if (string.IsNullOrWhiteSpace(request.Description) || request.Description.Trim().Length < 10)
            throw new ValidationAppException("اكتب وصف المشكلة (10 حروف على الأقل).");

        if (string.IsNullOrWhiteSpace(request.AddressDetails))
            throw new ValidationAppException("اكتب العنوان بالتفصيل.");

        var contactPhone = await ResolveContactPhoneAsync(customer, request.ContactPhone, ct);

        // The visit fee comes from the admin settings (a fixed amount or per trade) and is stored on the request as a snapshot.
        var visitFee = await _visitFees.ResolveAsync(trade.Id, ct);

        var entity = new ServiceRequest
        {
            RequestNumber = await _requests.NextRequestNumberAsync(ct),
            CustomerProfileId = customer.Id,
            TradeId = trade.Id,
            Description = request.Description.Trim(),
            AddressDetails = request.AddressDetails.Trim(),
            ContactPhone = contactPhone,
            VisitFeeAmount = visitFee.Amount,
            VisitFeeMode = visitFee.Mode,
            VisitFeeNote = visitFee.Note,
            Status = RequestStatus.Pending
        };

        if (request.PhotoUrls is { Count: > 0 })
        {
            var order = 0;
            foreach (var url in request.PhotoUrls.Where(u => !string.IsNullOrWhiteSpace(u)))
            {
                entity.Photos.Add(new RequestPhoto { Url = url.Trim(), SortOrder = order++ });
            }
        }

        entity.History.Add(new RequestStatusHistory
        {
            FromStatus = null,
            ToStatus = RequestStatus.Pending,
            ChangedAt = DateTime.UtcNow,
            Note = "Request created"
        });

        await _requests.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(entity.Id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }

    /// <summary>
    /// The contact number: it can be one of the customer's numbers or a number typed at request time.
    /// If nothing is sent we use the default number, and if there are no numbers at all we ask the customer to add one.
    /// </summary>
    private async Task<string> ResolveContactPhoneAsync(CustomerProfile customer, string? requested, CancellationToken ct)
    {
        if (!string.IsNullOrWhiteSpace(requested))
        {
            var normalized = PhoneNumber.Normalize(requested);
            if (!PhoneNumber.IsValid(normalized))
                throw new ValidationAppException("رقم التواصل مش صحيح.");

            var saved = await _phones.FindByNumberAsync(customer.Id, normalized, ct);
            return saved?.Phone ?? normalized;
        }

        var defaultPhone = await _phones.GetDefaultNumberAsync(customer.Id, ct);
        return defaultPhone
               ?? throw new ValidationAppException("ضيف رقم تواصل لحسابك الأول، أو اكتب رقم التواصل في الطلب.");
    }
}
