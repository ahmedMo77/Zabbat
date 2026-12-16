namespace Zabbat.Application.Common.Models;

/// <summary>
/// One page envelope for every list that grows. The default shape of the endpoints is still a plain array,
/// and this envelope is returned only when the request sends paged=true - so the app and the admin panel do not break.
/// </summary>
public record PageDto<T>(
    IReadOnlyList<T> Items,
    int Total,
    int Page,
    int PageSize,
    int TotalPages)
{
    public static PageDto<T> Create(IReadOnlyList<T> items, int total, int page, int pageSize)
    {
        var safePageSize = pageSize <= 0 ? 20 : Math.Min(pageSize, 200);
        var safePage = page <= 0 ? 1 : page;
        var totalPages = total == 0 ? 0 : (int)Math.Ceiling(total / (double)safePageSize);

        return new PageDto<T>(items, total, safePage, safePageSize, totalPages);
    }
}
