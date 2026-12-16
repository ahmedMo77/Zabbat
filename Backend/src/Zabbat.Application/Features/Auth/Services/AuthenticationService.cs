using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Application.Features.Auth.Services;

/// <summary>Sign-in and identity verification only. Login is by email and password.</summary>
public class AuthenticationService : IAuthenticationService
{
    private readonly IIdentityService _identity;
    private readonly IAuthSessionFactory _sessions;
    private readonly IAuthUserResolver _resolver;
    private readonly ICurrentUser _currentUser;

    public AuthenticationService(
        IIdentityService identity,
        IAuthSessionFactory sessions,
        IAuthUserResolver resolver,
        ICurrentUser currentUser)
    {
        _identity = identity;
        _sessions = sessions;
        _resolver = resolver;
        _currentUser = currentUser;
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrWhiteSpace(request.Password))
            throw new ValidationAppException("اكتب الإيميل والباسورد.");

        var check = await _identity.ValidateCredentialsAsync(request.Email.Trim().ToLowerInvariant(), request.Password, ct);

        if (check.LockedOut)
            throw new TooManyRequestsAppException(
                "الحساب مقفول مؤقتًا بعد محاولات دخول غلط. جرّب تاني بعد 15 دقيقة.",
                TooManyRequestsAppException.AccountLocked);

        // Exactly the same message for a wrong email and a wrong password (so nobody can learn who is registered)
        if (!check.Succeeded || check.Identity is null)
            throw new UnauthorizedAppException("الإيميل أو الباسورد غلط.", "invalid_credentials");

        // The password is right but the email was never confirmed: the app has to open the code screen
        if (!check.Identity.EmailConfirmed)
            throw new ForbiddenAppException(
                "أكد إيميلك الأول. اكتب الكود اللي بعتناهولك، أو اطلب كود جديد.",
                ForbiddenAppException.EmailNotVerified);

        return await _sessions.CreateAsync(check.Identity, ct);
    }

    public async Task<UserInfoDto> GetCurrentUserAsync(CancellationToken ct = default)
    {
        if (_currentUser.UserId is null)
            throw new UnauthorizedAppException();

        var user = await _identity.FindByIdAsync(_currentUser.UserId.Value, ct)
                   ?? throw new NotFoundAppException("المستخدم مش موجود.");

        return await _resolver.ResolveAsync(user, ct);
    }
}
