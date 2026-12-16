using Zabbat.Application.Features.Dashboard.Models;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IServiceRequestRepository
{
    Task<ServiceRequest?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<ServiceRequest?> GetByIdWithDetailsAsync(Guid id, CancellationToken ct = default);
    Task<List<ServiceRequest>> ListForCustomerAsync(Guid customerProfileId, RequestStatus? status, CancellationToken ct = default);
    Task<List<ServiceRequest>> ListForTechnicianAsync(Guid technicianId, RequestStatus? status, CancellationToken ct = default);
    Task<List<ServiceRequest>> ListForCustomerPagedAsync(Guid customerProfileId, RequestStatus? status, int skip, int take, CancellationToken ct = default);
    Task<int> CountForCustomerWithStatusAsync(Guid customerProfileId, RequestStatus? status, CancellationToken ct = default);
    Task<List<ServiceRequest>> ListForTechnicianPagedAsync(Guid technicianId, RequestStatus? status, int skip, int take, CancellationToken ct = default);
    Task<int> CountForTechnicianAsync(Guid technicianId, RequestStatus? status, CancellationToken ct = default);
    Task<List<ServiceRequest>> ListForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default);
    Task<int> CountForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default);
    Task<List<StatusCount>> GetStatusCountsAsync(DateTime? from, DateTime? to, CancellationToken ct = default);
    Task<DashboardTotals> GetTotalsAsync(DateTime? from, DateTime? to, CancellationToken ct = default);
    Task<List<DailyPoint>> GetDailySeriesAsync(DateTime from, DateTime to, CancellationToken ct = default);
    Task<List<TopTechnicianByTrade>> GetTopTechniciansByTradeAsync(IReadOnlyCollection<Guid> tradeIds, DateTime? from, DateTime? to, int takePerTrade, CancellationToken ct = default);
    Task<int> CountForCustomerAsync(Guid customerProfileId, CancellationToken ct = default);
    Task<string> NextRequestNumberAsync(CancellationToken ct = default);
    Task AddAsync(ServiceRequest request, CancellationToken ct = default);
    Task AddHistoryAsync(RequestStatusHistory history, CancellationToken ct = default);
    void Update(ServiceRequest request);
}
