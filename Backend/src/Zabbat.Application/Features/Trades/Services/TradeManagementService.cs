using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Trades.DTOs;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Features.Trades.Mappings;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Trades.Services;

public class TradeManagementService : ITradeManagementService
{
    private readonly ITradeRepository _trades;
    private readonly IUnitOfWork _unitOfWork;

    public TradeManagementService(ITradeRepository trades, IUnitOfWork unitOfWork)
    {
        _trades = trades;
        _unitOfWork = unitOfWork;
    }

    public async Task<TradeDto> CreateAsync(CreateTradeRequest request, CancellationToken ct = default)
    {
        ValidateName(request.Name);

        if (await _trades.NameExistsAsync(request.Name.Trim(), null, ct))
            throw new ConflictAppException("فيه صنعة بنفس الاسم موجودة بالفعل.");

        var trade = new Trade
        {
            Name = request.Name.Trim(),
            IconKey = request.IconKey?.Trim(),
            Description = request.Description?.Trim(),
            SortOrder = request.SortOrder,
            IsActive = true
        };

        await _trades.AddAsync(trade, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        return trade.ToDto();
    }

    public async Task<TradeDto> UpdateAsync(Guid id, UpdateTradeRequest request, CancellationToken ct = default)
    {
        ValidateName(request.Name);

        var trade = await _trades.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الصنعة مش موجودة.");

        if (await _trades.NameExistsAsync(request.Name.Trim(), id, ct))
            throw new ConflictAppException("فيه صنعة بنفس الاسم موجودة بالفعل.");

        trade.Name = request.Name.Trim();
        trade.IconKey = request.IconKey?.Trim();
        trade.Description = request.Description?.Trim();
        trade.SortOrder = request.SortOrder;
        trade.IsActive = request.IsActive;

        _trades.Update(trade);
        await _unitOfWork.SaveChangesAsync(ct);
        return trade.ToDto();
    }

    private static void ValidateName(string? name)
    {
        if (string.IsNullOrWhiteSpace(name) || name.Trim().Length < 2)
            throw new ValidationAppException("اكتب اسم الصنعة.");
    }
}
