using Microsoft.Extensions.Caching.Memory;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// An in-memory counter (IMemoryCache). Enough for a single server; once there is more than one instance
/// it should move to Redis, and that needs no change in any other service.
/// </summary>
public class MemoryOtpThrottle : IOtpThrottle
{
    private static readonly TimeSpan Window = TimeSpan.FromMinutes(15);
    private const int MaxSendsPerDestination = 5;
    private const int MaxVerifiesPerUser = 10;

    private readonly IMemoryCache _cache;

    public MemoryOtpThrottle(IMemoryCache cache) => _cache = cache;

    public void CheckSend(string destination)
    {
        var key = "otp:send:" + (destination ?? string.Empty).Trim().ToLowerInvariant();
        var count = Bump(key, Window);
        if (count > MaxSendsPerDestination)
            throw new TooManyRequestsAppException("طلبت أكواد كتير على نفس الرقم أو الإيميل. استنى شوية وجرّب تاني.");
    }

    public void CheckVerify(Guid userId)
    {
        var key = "otp:verify:" + userId;
        var count = Bump(key, Window);
        if (count > MaxVerifiesPerUser)
            throw new TooManyRequestsAppException("محاولات تحقق كتير. استنى شوية وجرّب تاني.");
    }

    private int Bump(string key, TimeSpan window)
    {
        var count = _cache.TryGetValue(key, out int existing) ? existing + 1 : 1;
        _cache.Set(key, count, new MemoryCacheEntryOptions { AbsoluteExpirationRelativeToNow = window });
        return count;
    }
}
