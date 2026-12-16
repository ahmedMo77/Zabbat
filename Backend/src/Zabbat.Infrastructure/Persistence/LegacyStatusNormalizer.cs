using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Infrastructure.Persistence;

/// <summary>
/// v12 removed the quote step from the flow. A request that was sitting in one of the quote statuses when the new
/// build took over cannot be moved by anybody any more (the technician has no quote button, the customer has no
/// accept button, and the admin routes only touch disputes), so it would stay there for ever.
///
/// This sweep runs once at startup, moves only rows in those legacy statuses to the status that means the same
/// thing in the current flow, writes a history row for each one, and logs the count. It is idempotent: after the
/// first run there is nothing left in those statuses, so later starts do nothing and log nothing.
///
/// It never touches a row in a status the current flow uses.
/// </summary>
public static class LegacyStatusNormalizer
{
    /// <summary>From -> To, with the note written into the status history.</summary>
    private static readonly (RequestStatus From, RequestStatus To, string Note)[] Sweeps =
    {
        // The technician had arrived and sent a price; the customer never answered. In the current flow the price
        // is agreed verbally, so the request goes back to "arrived" and the technician can start the repair, enter
        // the amount collected, or record a refusal. No money is touched.
        (RequestStatus.QuotePending, RequestStatus.Arrived,
            "v12 normalization: the quote step was removed, so the request returns to Arrived and the technician continues from there"),

        // The customer had accepted the price and the repair was under way.
        (RequestStatus.QuoteAccepted, RequestStatus.InProgress,
            "v12 normalization: the quote step was removed, so an accepted quote becomes the repair in progress"),

        // A refused quote was the terminal refusal at the visit fee, which is exactly what Refused means.
        (RequestStatus.QuoteRefused, RequestStatus.Refused,
            "v12 normalization: the quote step was removed, so a refused quote becomes the refusal at the visit fee"),

        // The legacy waiting state meant the same as the current one: the amount is recorded and the customer has
        // not confirmed it yet.
        (RequestStatus.AwaitingApproval, RequestStatus.AwaitingCustomerConfirmation,
            "v12 normalization: the legacy waiting-for-approval state becomes waiting for the customer to confirm the amount"),

        // The legacy terminal state: the customer confirmed the amount and rated the technician. Closed is exactly
        // that in the current flow. Without this move the row is invisible to every screen that counts Closed, which
        // is how a technician can end up with money and ratings but zero completed work.
        (RequestStatus.Completed, RequestStatus.Closed,
            "v12 normalization: the legacy completed state becomes Closed, the current name for the same ending")
    };

    /// <summary>The English sentences earlier versions wrote into every new request as its visit-fee snapshot.</summary>
    private static readonly string[] LegacyEnglishNotes =
    {
        "The visit and inspection fee is 100 EGP, added on top of the repair price.",
        "The visit and inspection fee is set by the admin."
    };

    /// <summary>
    /// Rewrites the visit-fee note on existing requests that still carry one of the English sentences above, using
    /// the same Arabic sentence the settings endpoint and new requests now use, with that row's own amount and mode.
    /// A note that says anything else is left alone: it is either the admin's words or already Arabic.
    /// </summary>
    public static async Task<int> NormalizeVisitFeeNotesAsync(AppDbContext db, ILogger logger, CancellationToken ct = default)
    {
        var rows = await db.ServiceRequests
            .Where(r => r.VisitFeeNote != null && LegacyEnglishNotes.Contains(r.VisitFeeNote))
            .ToListAsync(ct);

        if (rows.Count == 0) return 0;

        var settings = await db.Settings.FirstOrDefaultAsync(ct);
        var currency = settings?.Currency ?? "EGP";

        foreach (var row in rows)
        {
            row.VisitFeeNote = Application.Features.Settings.Services.VisitFeeNoteText
                .ForCustomer(row.VisitFeeNote, row.VisitFeeAmount, row.VisitFeeMode, currency);
        }

        await db.SaveChangesAsync(ct);

        logger.LogInformation(
            "v12 normalization: the visit-fee note on {Count} request(s) was rewritten in Arabic.", rows.Count);

        return rows.Count;
    }

    /// <summary>Moves the legacy rows and returns how many were moved in total.</summary>
    public static async Task<int> RunAsync(AppDbContext db, ILogger logger, CancellationToken ct = default)
    {
        var total = 0;

        foreach (var (from, to, note) in Sweeps)
        {
            var rows = await db.ServiceRequests.Where(r => r.Status == from).ToListAsync(ct);

            if (rows.Count == 0) continue;

            var now = DateTime.UtcNow;

            foreach (var row in rows)
            {
                row.Status = to;

                db.RequestStatusHistories.Add(new RequestStatusHistory
                {
                    ServiceRequestId = row.Id,
                    FromStatus = from,
                    ToStatus = to,
                    ChangedByUserId = null,
                    Note = note,
                    ChangedAt = now
                });
            }

            await db.SaveChangesAsync(ct);

            logger.LogInformation(
                "v12 normalization: {Count} request(s) moved from {From} to {To}.",
                rows.Count, from, to);

            total += rows.Count;
        }

        if (total > 0)
        {
            logger.LogWarning(
                "v12 normalization finished: {Total} request(s) that were stuck in a removed status now sit in a status the current flow can move forward from.",
                total);
        }

        return total;
    }
}
