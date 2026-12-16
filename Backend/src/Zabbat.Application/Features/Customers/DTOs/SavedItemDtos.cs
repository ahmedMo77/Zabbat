namespace Zabbat.Application.Features.Customers.DTOs;

/// <summary>One saved address as the app shows it.</summary>
public record CustomerAddressDto(Guid Id, string Label, string Text);

/// <summary>A new saved address. Both parts are required, trimmed and bounded (label 50, text 300).</summary>
public record AddCustomerAddressRequest(string? Label, string? Text);
