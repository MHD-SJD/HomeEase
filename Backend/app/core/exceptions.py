"""
Custom exceptions for HomeEase backend.
"""

from typing import Optional, Dict, Any
from fastapi import HTTPException, status


class HomeEaseException(Exception):
    """Base exception for HomeEase."""
    pass


class BusinessError(HomeEaseException):
    """Business logic error."""
    def __init__(
        self,
        message: str,
        error_code: str = "BUSINESS_ERROR",
        details: Optional[Dict[str, Any]] = None
    ):
        self.message = message
        self.error_code = error_code
        self.details = details or {}
        super().__init__(message)


class NotFoundError(HomeEaseException):
    """Resource not found error."""
    def __init__(
        self,
        resource: str,
        identifier: str,
        message: Optional[str] = None
    ):
        self.resource = resource
        self.identifier = identifier
        self.message = message or f"{resource} with {identifier} not found"
        self.error_code = "NOT_FOUND"
        super().__init__(self.message)


class ValidationError(HomeEaseException):
    """Validation error."""
    def __init__(
        self,
        message: str,
        errors: Optional[Dict[str, Any]] = None,
        error_code: str = "VALIDATION_ERROR"
    ):
        self.message = message
        self.errors = errors or {}
        self.error_code = error_code
        super().__init__(message)


class UnauthorizedError(HomeEaseException):
    """Authentication error."""
    def __init__(
        self,
        message: str = "Authentication required",
        error_code: str = "UNAUTHORIZED"
    ):
        self.message = message
        self.error_code = error_code
        super().__init__(message)


class ForbiddenError(HomeEaseException):
    """Authorization error."""
    def __init__(
        self,
        message: str = "You don't have permission to access this resource",
        error_code: str = "FORBIDDEN"
    ):
        self.message = message
        self.error_code = error_code
        super().__init__(message)


class ConflictError(HomeEaseException):
    """Conflict error."""
    def __init__(
        self,
        message: str,
        error_code: str = "CONFLICT"
    ):
        self.message = message
        self.error_code = error_code
        super().__init__(message)


class RateLimitError(HomeEaseException):
    """Rate limit error."""
    def __init__(
        self,
        message: str = "Rate limit exceeded. Please try again later.",
        error_code: str = "RATE_LIMIT_EXCEEDED"
    ):
        self.message = message
        self.error_code = error_code
        super().__init__(message)


# HTTP Exception Factories

def http_exception(
    status_code: int,
    message: str,
    error_code: str,
    details: Optional[Dict[str, Any]] = None
) -> HTTPException:
    """Create HTTP exception with consistent format."""
    return HTTPException(
        status_code=status_code,
        detail={
            "success": False,
            "message": message,
            "error_code": error_code,
            "details": details
        }
    )


def bad_request(
    message: str,
    error_code: str = "BAD_REQUEST",
    details: Optional[Dict[str, Any]] = None
) -> HTTPException:
    return http_exception(
        status.HTTP_400_BAD_REQUEST,
        message,
        error_code,
        details
    )


def unauthorized(
    message: str = "Authentication required",
    error_code: str = "UNAUTHORIZED"
) -> HTTPException:
    return http_exception(
        status.HTTP_401_UNAUTHORIZED,
        message,
        error_code
    )


def forbidden(
    message: str = "You don't have permission to access this resource",
    error_code: str = "FORBIDDEN"
) -> HTTPException:
    return http_exception(
        status.HTTP_403_FORBIDDEN,
        message,
        error_code
    )


def not_found(
    resource: str,
    identifier: str,
    message: Optional[str] = None
) -> HTTPException:
    msg = message or f"{resource} with {identifier} not found"
    return http_exception(
        status.HTTP_404_NOT_FOUND,
        msg,
        "NOT_FOUND"
    )


def conflict(
    message: str,
    error_code: str = "CONFLICT"
) -> HTTPException:
    return http_exception(
        status.HTTP_409_CONFLICT,
        message,
        error_code
    )


def unprocessable(
    message: str,
    error_code: str = "UNPROCESSABLE_ENTITY",
    details: Optional[Dict[str, Any]] = None
) -> HTTPException:
    return http_exception(
        status.HTTP_422_UNPROCESSABLE_ENTITY,
        message,
        error_code,
        details
    )


def too_many_requests(
    message: str = "Rate limit exceeded",
    error_code: str = "RATE_LIMIT_EXCEEDED"
) -> HTTPException:
    return http_exception(
        status.HTTP_429_TOO_MANY_REQUESTS,
        message,
        error_code
    )