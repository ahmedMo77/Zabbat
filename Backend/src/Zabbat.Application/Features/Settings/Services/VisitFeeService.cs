using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Services;

public class VisitFeeService : IVisitFeeService
{
    private readonly ISettingsAccessor _accessor;
    private readonly ISettingsRepository _settings;

    public VisitFeeService(ISettingsAccessor accessor, ISettingsRepository settings)
    {
        _accessor = accessor;
        _settings = settings;
    }

    public async Task<VisitFeeSnapshot> ResolveAsync(Guid tradeId, CancellationToken ct = default)
    {
        var settings = await _accessor.GetOrCreateAsync(ct);

        var amount = settings.VisitFeeAmount;

        if (settings.VisitFeeBasis == VisitFeeBasis.PerTrade)
        {
            var fees = await _settings.ListTradeFeesAsync(ct);
            var match = fees.FirstOrDefault(f => f.TradeId == tradeId);
            if (match is not null) amount = match.Amount;
        }

        // The note is snapshotted in Arabic, the same sentence the settings endpoint builds: the request row keeps
        // it and GET /api/requests/{id} shows it to the customer, so it must never be the old English seed text.
        var note = VisitFeeNoteText.ForCustomer(settings.VisitFeeNote, amount, settings.VisitFeeMode, settings.Currency);

        return new VisitFeeSnapshot(amount, settings.VisitFeeMode, note);
    }

    // ApplyToRequestAsync was removed in v12: the visit fee is written on the request once, at creation.
    // Nothing may re-read the settings onto an existing request, so a later change to the fee can never
    // change a request that already exists (including one that ends as a refusal).
}
