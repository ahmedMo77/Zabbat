namespace Zabbat.Domain.Enums;

/// <summary>
/// Human labels for the API responses. They are Arabic because they are shown to people (the customer app, the
/// technician app and the admin panel are all Arabic). The enum values themselves stay English, and every client
/// keeps switching on those - only the label text is translated here.
/// </summary>
public static class RequestStatusLabels
{
    public static string ToDisplayName(this RequestStatus status) => status switch
    {
        RequestStatus.Pending => "مستني تعيين فني",
        RequestStatus.Assigned => "تم تعيين فني",
        RequestStatus.OnTheWay => "الفني في الطريق",
        RequestStatus.Arrived => "الفني وصل",
        RequestStatus.InProgress => "جاري التصليح",
        RequestStatus.AwaitingApproval => "مستني تأكيد المبلغ",
        RequestStatus.PriceDisputed => "فيه خلاف على المبلغ",
        RequestStatus.Completed => "تم",
        RequestStatus.Refused => "العميل رفض التصليح",
        RequestStatus.Cancelled => "ملغي",
        RequestStatus.QuotePending => "مستني موافقة العميل على عرض السعر",
        RequestStatus.QuoteAccepted => "العميل وافق على عرض السعر",
        RequestStatus.QuoteRefused => "العميل رفض عرض السعر",
        RequestStatus.AwaitingCustomerConfirmation => "مستني تأكيد العميل للمبلغ",
        RequestStatus.Closed => "مقفول",
        RequestStatus.ResolvedByAdmin => "اتحل من الإدارة",
        _ => status.ToString()
    };
}

public static class VisitFeeModeLabels
{
    public static string ToDisplayName(this VisitFeeMode mode) => mode switch
    {
        VisitFeeMode.AddedOnTop => "بتتضاف على سعر التصليح",
        VisitFeeMode.IncludedInRepair => "داخلة جوه سعر التصليح",
        VisitFeeMode.Free => "مجانًا",
        _ => mode.ToString()
    };
}

public static class VisitFeeBasisLabels
{
    public static string ToDisplayName(this VisitFeeBasis basis) => basis switch
    {
        VisitFeeBasis.Fixed => "مبلغ ثابت",
        VisitFeeBasis.PerTrade => "لكل صنعة",
        _ => basis.ToString()
    };
}
