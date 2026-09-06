"""
Logging configuration for HomeEase backend.
"""

import logging
import sys
from typing import Optional
from logging.handlers import RotatingFileHandler

from app.core.config import settings


def get_logger(name: str, level: Optional[str] = None) -> logging.Logger:
    """Get configured logger instance."""
    logger = logging.getLogger(name)

    # Only configure if not already configured
    if logger.handlers:
        return logger

    log_level = getattr(logging, (level or settings.LOG_LEVEL).upper())

    # Set logger level
    logger.setLevel(log_level)

    # Create console handler
    console_handler = logging.StreamHandler(sys.stdout)
    console_handler.setLevel(log_level)

    # Create formatter
    if settings.LOG_FORMAT.lower() == "json":
        # JSON formatter for production
        formatter = logging.Formatter(
            '{"time": "%(asctime)s", "name": "%(name)s", "level": "%(levelname)s", '
            '"message": "%(message)s", "module": "%(module)s", "line": %(lineno)d}'
        )
    else:
        # Text formatter for development
        formatter = logging.Formatter(
            '%(asctime)s - %(name)s - %(levelname)s - %(message)s'
        )

    console_handler.setFormatter(formatter)
    logger.addHandler(console_handler)

    # Add file handler for production
    if settings.is_production:
        file_handler = RotatingFileHandler(
            "logs/app.log",
            maxBytes=10485760,  # 10MB
            backupCount=5
        )
        file_handler.setLevel(logging.WARNING)
        file_handler.setFormatter(formatter)
        logger.addHandler(file_handler)

    return logger


# Application logger
app_logger = get_logger("homeease")

# Database logger
db_logger = get_logger("homeease.db", level="WARNING")

# API logger
api_logger = get_logger("homeease.api")

# Security logger
security_logger = get_logger("homeease.security")


class LoggerMixin:
    """Mixin to provide logger to classes."""

    @property
    def logger(self) -> logging.Logger:
        """Get logger for the class."""
        return get_logger(f"{__name__}.{self.__class__.__name__}")


def log_exception(logger: logging.Logger, exception: Exception, context: str = ""):
    """Log exception with context."""
    logger.error(
        f"Exception occurred: {context} - {str(exception)}",
        exc_info=True
    )