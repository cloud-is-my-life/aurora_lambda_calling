from collections.abc import Mapping
from datetime import datetime, timezone
from typing import Protocol


class LambdaContext(Protocol):
    aws_request_id: str


def lambda_handler(event: Mapping[str, object], context: LambdaContext) -> dict[str, object]:
    email_raw = str(event.get("email", "")).strip().lower()
    blocked_domains = {"mailinator.com", "tempmail.com", "10minutemail.com"}

    allow = False
    reason = "invalid_email"

    if "@" in email_raw:
        domain = email_raw.split("@", 1)[1]
        allow = domain not in blocked_domains
        reason = "ok" if allow else "blocked_domain"

    payload = {
        "allow": allow,
        "reason": reason,
        "email": email_raw,
        "request_id": context.aws_request_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }

    return payload
