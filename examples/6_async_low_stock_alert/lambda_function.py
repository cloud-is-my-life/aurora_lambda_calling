from collections.abc import Mapping
from datetime import datetime, timezone
from typing import Protocol


class LambdaContext(Protocol):
    aws_request_id: str


def lambda_handler(event: Mapping[str, object], context: LambdaContext) -> dict[str, object]:
    payload = {
        "ok": True,
        "event": event.get("event"),
        "sku": event.get("sku"),
        "new_qty": event.get("new_qty"),
        "threshold_qty": event.get("threshold_qty"),
        "should_alert": True,
        "request_id": context.aws_request_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }
    return payload
