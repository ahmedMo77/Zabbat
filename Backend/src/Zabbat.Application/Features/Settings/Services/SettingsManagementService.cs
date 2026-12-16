using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Settings.DTOs;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Services;

public class SettingsManagementService : ISettingsManagementService
{
    private readonly ISettingsAccessor _accessor;
    private readonly ISettingsRepository _settings;
    private readonly ITradeRepository _trades;
    private readonly ICurrentUser _currentUser;
    private readonly IUnitOfWork _unitOfWork;

    public SettingsManagementService(
        ISettingsAccessor accessor,
        ISettingsRepository settings,
        ITradeRepository trades,
        ICurrentUser currentUser,
        IUnitOfWork unitOfWork)
    {
        _accessor = accessor;
        _settings = settings;
        _trades = trades;
        _currentUser = currentUser;
        _unitOfWork = unitOfWork;
    }

    public async Task<AdminSettingsDto> UpdateAsync(UpdateSettingsRequest request, CancellationToken ct = default)
    {
        if (request.VisitFeeAmount < 0)
            throw new ValidationAppException("رسوم الزيارة مينفعش تكون أقل من صفر.");

        if (!Enum.IsDefined(typeof(VisitFeeMode), request.VisitFeeMode))
            throw new ValidationAppException("نوع رسوم الزيارة غير معروف.");

        var settings = await _accessor.GetOrCreateAsync(ct);

        settings.VisitFeeAmount = request.VisitFeeAmount;
        settings.VisitFeeMode = request.VisitFeeMode;
        settings.VisitFeeNote = request.VisitFeeNote?.Trim();
        settings.UpdatedAt = DateTime.UtcNow;
        settings.UpdatedByUserId = _currentUser.UserId;

        _settings.Update(settings);
        await _unitOfWork.SaveChangesAsync(ct);

        return new AdminSettingsDto(
            settings.VisitFeeAmount,
            settings.VisitFeeMode,
            settings.VisitFeeMode.ToDisplayName(),
            settings.VisitFeeNote,
            settings.Currency,
            settings.UpdatedAt);
    }

    public async Task<VisitFeeSettingsDto> GetVisitFeeAsync(CancellationToken ct = default)
    {
        var settings = await _accessor.GetOrCreateAsync(ct);
        var fees = await _settings.ListTradeFeesAsync(ct);
        var trades = await _trades.ListAsync(false, ct);

        var perTrade = fees
            .Select(f => new TradeVisitFeeDto(
                f.TradeId,
                trades.FirstOrDefault(t => t.Id == f.TradeId)?.Name ?? string.Empty,
                f.Amount))
            .OrderBy(f => f.TradeName)
            .ToList();

        return new VisitFeeSettingsDto(
            settings.VisitFeeBasis == VisitFeeBasis.PerTrade ? "perTrade" : "fixed",
            settings.VisitFeeAmount,
            perTrade,
            settings.VisitFeeMode,
            settings.VisitFeeMode.ToDisplayName(),
            settings.Currency,
            settings.UpdatedAt);
    }

    public async Task<VisitFeeSettingsDto> UpdateVisitFeeAsync(UpdateVisitFeeSettingsRequest request, CancellationToken ct = default)
    {
        var basis = ParseBasis(request.Mode);
        var amount = Money.Require(request.Amount, "رسوم الزيارة");

        var settings = await _accessor.GetOrCreateAsync(ct);
        var trades = await _trades.ListAsync(false, ct);
        var knownTrades = trades.Select(t => t.Id).ToHashSet();

        var fees = new List<TradeVisitFee>();

        if (request.PerTrade is { Count: > 0 })
        {
            foreach (var item in request.PerTrade)
            {
                if (!knownTrades.Contains(item.TradeId))
                    throw new ValidationAppException("فيه صنعة في قائمة رسوم الزيارة مش موجودة.");

                if (fees.Any(f => f.TradeId == item.TradeId))
                    throw new ValidationAppException("نفس الصنعة متكررة في قائمة رسوم الزيارة.");

                fees.Add(new TradeVisitFee
                {
                    TradeId = item.TradeId,
                    Amount = Money.Require(item.Amount, "رسوم الزيارة للصنعة")
                });
            }
        }

        if (basis == VisitFeeBasis.PerTrade && fees.Count == 0)
            throw new ValidationAppException("اخترت \"لكل صنعة\"، فلازم تحدد رسوم لصنعة واحدة على الأقل.");

        settings.VisitFeeBasis = basis;
        settings.VisitFeeAmount = amount;
        settings.UpdatedAt = DateTime.UtcNow;
        settings.UpdatedByUserId = _currentUser.UserId;

        _settings.Update(settings);
        await _settings.ReplaceTradeFeesAsync(fees, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _settings.ListTradeFeesAsync(ct);

        return new VisitFeeSettingsDto(
            settings.VisitFeeBasis == VisitFeeBasis.PerTrade ? "perTrade" : "fixed",
            settings.VisitFeeAmount,
            saved.Select(f => new TradeVisitFeeDto(
                    f.TradeId,
                    trades.FirstOrDefault(t => t.Id == f.TradeId)?.Name ?? string.Empty,
                    f.Amount))
                .OrderBy(f => f.TradeName)
                .ToList(),
            settings.VisitFeeMode,
            settings.VisitFeeMode.ToDisplayName(),
            settings.Currency,
            settings.UpdatedAt);
    }

    private static VisitFeeBasis ParseBasis(string? mode)
    {
        var value = (mode ?? string.Empty).Trim();

        if (value.Equals("fixed", StringComparison.OrdinalIgnoreCase)) return VisitFeeBasis.Fixed;
        if (value.Equals("perTrade", StringComparison.OrdinalIgnoreCase)) return VisitFeeBasis.PerTrade;
        if (value.Equals("per_trade", StringComparison.OrdinalIgnoreCase)) return VisitFeeBasis.PerTrade;

        throw new ValidationAppException("mode لازم يكون fixed أو perTrade.");
    }
}
