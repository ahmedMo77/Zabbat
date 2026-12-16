using System.Collections.Concurrent;
using Zabbat.Application.Abstractions.Security;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// An in-memory counter of failed login attempts per IP.
/// 10 wrong attempts within 15 minutes means that network is blocked for 15 minutes.
/// </summary>
public class MemoryLoginThrottle : ILoginThrottle
{
    private const int MaxFailures = 10;
    private static readonly TimeSpan Window = TimeSpan.FromMinutes(15);
    private static readonly TimeSpan BlockDuration = TimeSpan.FromMinutes(15);

    private sealed class Entry
    {
        public int Failures;
        public DateTime WindowStart = DateTime.UtcNow;
        public DateTime? BlockedUntil;
    }

    private readonly ConcurrentDictionary<string, Entry> _entries = new();
    private DateTime _lastSweep = DateTime.UtcNow;

    public bool IsBlocked(string ip)
    {
        Sweep();

        if (!_entries.TryGetValue(ip, out var entry) || entry.BlockedUntil is null) return false;

        if (entry.BlockedUntil.Value > DateTime.UtcNow) return true;

        _entries.TryRemove(ip, out _);
        return false;
    }

    public void RecordFailure(string ip)
    {
        var entry = _entries.GetOrAdd(ip, _ => new Entry());

        lock (entry)
        {
            if (DateTime.UtcNow - entry.WindowStart > Window)
            {
                entry.Failures = 0;
                entry.WindowStart = DateTime.UtcNow;
            }

            entry.Failures++;

            if (entry.Failures >= MaxFailures)
            {
                entry.BlockedUntil = DateTime.UtcNow.Add(BlockDuration);
                entry.Failures = 0;
            }
        }
    }

    public void Reset(string ip) => _entries.TryRemove(ip, out _);

    /// <summary>Clean up old entries so the memory does not grow.</summary>
    private void Sweep()
    {
        if (DateTime.UtcNow - _lastSweep < TimeSpan.FromMinutes(5)) return;
        _lastSweep = DateTime.UtcNow;

        foreach (var pair in _entries)
        {
            var stale = pair.Value.BlockedUntil is null
                ? DateTime.UtcNow - pair.Value.WindowStart > Window
                : pair.Value.BlockedUntil.Value <= DateTime.UtcNow;

            if (stale) _entries.TryRemove(pair.Key, out _);
        }
    }
}
