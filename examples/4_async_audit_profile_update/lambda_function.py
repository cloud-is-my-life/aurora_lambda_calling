from collections.abc import Mapping
from datetime import datetime, timezone
from typing import Protocol


class LambdaContext(Protocol):
    aws_request_id: str


def lambda_handler(event: Mapping[str, object], context: LambdaContext) -> dict[str, object]:
    payload = {
        "ok": True,
        "event": event.get("event"),
        "user_id": event.get("user_id"),
        "changes": {
            "nickname": {
                "old": event.get("old_nickname"),
                "new": event.get("new_nickname"),
            },
            "phone": {"old": event.get("old_phone"), "new": event.get("new_phone")},
        },
        "request_id": context.aws_request_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }
    return payload
