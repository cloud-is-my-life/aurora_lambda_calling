from collections.abc import Mapping
from datetime import datetime, timezone
from typing import Protocol


class LambdaContext(Protocol):
    aws_request_id: str


def lambda_handler(event: Mapping[str, object], context: LambdaContext) -> dict[str, object]:
    payload = {
        "ok": True,
        "event": event.get("event"),
        "order_id": event.get("order_id"),
        "transition": f"{event.get('old_status')}->{event.get('new_status')}",
        "request_id": context.aws_request_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }
    return payload
