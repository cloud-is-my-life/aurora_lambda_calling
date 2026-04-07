# 8_proc_async_order_event

- `example.sql`: 트리거 없이 `CALL sp_emit_order_created_async(...)`로 `lambda_async`를 호출하는 패턴
- `lambda_function.py`: 주문 이벤트 payload를 받아 비동기 처리 응답을 반환

채점 포인트:

- `CREATE PROCEDURE`로 래핑된 호출 구조
- 애플리케이션/배치가 `CALL`만으로 이벤트 발행 가능
- 트리거 의존 없이 이벤트 발행 플로우 구성

---

## 이 예제가 어떻게 작동하는가

1. 주문 데이터는 일반 SQL로 저장됩니다.
2. 저장 후 애플리케이션이 `sp_emit_order_created_async`를 직접 호출합니다.
3. 프로시저 내부에서 `lambda_async`를 호출해 이벤트를 전달합니다.

트리거를 쓰지 않고 호출 시점을 애플리케이션 로직에서 제어하고 싶을 때 유용합니다.

---

## 실행 절차

1. `example.sql`의 Lambda ARN 교체
2. SQL 실행 후 `INSERT` + `CALL` 수행
3. CloudWatch Logs에서 `order_created_proc` 이벤트 확인

---

## 기대 결과

- `CALL sp_emit_order_created_async(...)` 실행 시 에러 없이 완료
- Lambda 로그에 `event=order_created_proc`와 `order_id` 확인

---

## 자주 실패하는 포인트

- INSERT만 하고 `CALL`을 빠뜨려 이벤트가 안 나가는 경우
- 프로시저 파라미터 타입/순서 불일치
