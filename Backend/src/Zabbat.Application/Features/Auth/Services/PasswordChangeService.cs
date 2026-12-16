using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Application.Features.Auth.Services;

/// <summary>Changing the password for a customer or technician while signed in, using the current password.</summary>
public class PasswordChangeService : IPasswordChangeService
{
    private readonly IIdentityService _identity;
    private readonly ICurrentUser _currentUser;

    public PasswordChangeService(IIdentityService identity, ICurrentUser currentUser)
    {
        _identity = identity;
        _currentUser = currentUser;
    }

    public async Task<MessageResponse> ChangeAsync(ChangePasswordRequest request, CancellationToken ct = default)
    {
        if (_currentUser.UserId is null)
            throw new UnauthorizedAppException();

        if (string.IsNullOrWhiteSpace(request.CurrentPassword))
            throw new ValidationAppException("اكتب الباسورد الحالي.");

        if (string.IsNullOrWhiteSpace(request.NewPassword) || request.NewPassword.Length < 6)
            throw new ValidationAppException("الباسورد الجديد لازم يكون 6 حروف أو أرقام على الأقل.");

        if (request.NewPassword == request.CurrentPassword)
            throw new ValidationAppException("الباسورد الجديد لازم يكون مختلف عن الحالي.");

        var result = await _identity.ChangePasswordAsync(_currentUser.UserId.Value, request.CurrentPassword, request.NewPassword, ct);
        if (!result.Succeeded)
            throw new ValidationAppException(result.Error ?? "Could not change the password.");

        return new MessageResponse("The password has been changed.");
    }
}
