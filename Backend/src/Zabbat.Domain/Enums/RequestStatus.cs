namespace Zabbat.Domain.Enums;

/// <summary>
/// The lifecycle of a request in Zabbat.
/// The last six states came with the money flow (quote -> acceptance -> collection -> customer confirmation -> close/dispute -> admin resolution).
/// </summary>
public enum RequestStatus
{
    Pending = 0,                    // The customer created the request, waiting for an admin to assign a technician
    Assigned = 1,                   // The admin assigned a technician
    OnTheWay = 2,                   // The technician is on the way (after this the customer can no longer cancel)
    Arrived = 3,                    // The technician arrived and is agreeing the price with the customer
    InProgress = 4,                 // The customer agreed and the technician is repairing
    AwaitingApproval = 5,           // (legacy) The technician entered the amount, waiting for the customer to confirm
    PriceDisputed = 6,              // The customer objects to the amount; needs admin intervention
    Completed = 7,                  // (legacy) The customer confirmed the amount and rated the technician
    Refused = 8,                    // The customer refused the repair; the technician collected the visit fee and the request was closed
    Cancelled = 9,                  // The customer cancelled before the technician moved

    QuotePending = 10,              // The technician sent a quote, waiting for the customer to accept or refuse
    QuoteAccepted = 11,             // The customer accepted the quote and the technician is repairing
    QuoteRefused = 12,              // The customer refused the quote; the request was closed at the visit fee
    AwaitingCustomerConfirmation = 13, // The technician recorded the amount collected, waiting for the customer to confirm the same amount
    Closed = 14,                    // The customer confirmed the same amount; the request was closed
    ResolvedByAdmin = 15            // The admin resolved the amount dispute
}
