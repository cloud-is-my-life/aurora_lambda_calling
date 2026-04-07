from collections.abc import Mapping
from datetime import datetime, timezone
from typing import Protocol


class LambdaContext(Protocol):
    aws_request_id: str


def lambda_handler(event: Mapping[str, object], context: LambdaContext) -> dict[str, object]:
    payload = {
        "ok": True,
        "topic": event.get("event"),
        "payment_id": event.get("payment_id"),
        "dispatched": True,
        "request_id": context.aws_request_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }
    return payload
