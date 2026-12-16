using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.DTOs;

public record PublicSettingsDto(
    decimal VisitFeeAmount,
    VisitFeeMode VisitFeeMode,
    string VisitFeeModeLabel,
    string? VisitFeeNote,
    string Currency);

public record AdminSettingsDto(
    decimal VisitFeeAmount,
    VisitFeeMode VisitFeeMode,
    string VisitFeeModeLabel,
    string? VisitFeeNote,
    string Currency,
    DateTime UpdatedAt);

public record UpdateSettingsRequest(decimal VisitFeeAmount, VisitFeeMode VisitFeeMode, string? VisitFeeNote);

public record TradeVisitFeeDto(Guid TradeId, string TradeName, decimal Amount);

/// <summary>Mode here means how the visit fee is determined: fixed or perTrade.</summary>
public record VisitFeeSettingsDto(
    string Mode,
    decimal Amount,
    IReadOnlyList<TradeVisitFeeDto> PerTrade,
    VisitFeeMode VisitFeeMode,
    string VisitFeeModeLabel,
    string Currency,
    DateTime UpdatedAt);

public record TradeVisitFeeInput(Guid TradeId, decimal Amount);

public record UpdateVisitFeeSettingsRequest(
    string Mode,
    decimal Amount,
    List<TradeVisitFeeInput>? PerTrade = null);
