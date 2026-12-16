using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Models;

public record StatusCount(RequestStatus Status, int Count);
