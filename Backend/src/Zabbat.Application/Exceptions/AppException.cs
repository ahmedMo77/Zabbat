namespace Zabbat.Application.Exceptions;

/// <summary>A business error; the middleware turns it into a JSON response with the right status code.</summary>
public class AppException : Exception
{
    public int StatusCode { get; }

    /// <summary>
    /// A stable response code (such as "account_locked") so clients can tell states apart without reading the Arabic message.
    /// It may be null when the error needs no distinction.
    /// </summary>
    public string? Code { get; }

    public object? Errors { get; }

    public AppException(string message, int statusCode = 400, object? errors = null, string? code = null) : base(message)
    {
        StatusCode = statusCode;
        Errors = errors;
        Code = code;
    }
}

public class ValidationAppException : AppException
{
    public ValidationAppException(string message, object? errors = null) : base(message, 400, errors) { }
}

public class UnauthorizedAppException : AppException
{
    public UnauthorizedAppException(string message = "You have to sign in first.", string? code = null)
        : base(message, 401, code: code) { }
}

public class ForbiddenAppException : AppException
{
    public ForbiddenAppException(string message = "You are not allowed to do this.", string? code = null)
        : base(message, 403, code: code) { }

    /// <summary>The account exists and the password is right, but the email has not been confirmed yet.</summary>
    public const string EmailNotVerified = "email_not_verified";
}

public class NotFoundAppException : AppException
{
    public NotFoundAppException(string message = "The item was not found.") : base(message, 404) { }
}

public class ConflictAppException : AppException
{
    public ConflictAppException(string message) : base(message, 409) { }
}

/// <summary>429: the user exceeded the allowed number of attempts in a short window.</summary>
public class TooManyRequestsAppException : AppException
{
    public TooManyRequestsAppException(string message, string? code = null) : base(message, 429, code: code) { }

    /// <summary>The account itself is locked after failed login attempts.</summary>
    public const string AccountLocked = "account_locked";

    /// <summary>The network/IP is blocked after too many failed attempts.</summary>
    public const string NetworkThrottled = "network_throttled";
}
