# 10_proc_batch_async_dispatch

- `example.sql`: 큐 테이블의 READY 항목을 프로시저에서 순회하며 `lambda_async`로 배치 전송
- `lambda_function.py`: 배치 디스패치 이벤트를 수신해 처리 결과를 반환

채점 포인트:

- 커서(cursor) 기반 루프 프로시저 구현
- 행 단위 디스패치 + 상태 업데이트(`READY -> SENT`)
- 배치 크기(`p_limit`) 제어 가능

---

## 이 예제가 어떻게 작동하는가

1. `order_dispatch_queue`에 READY 데이터가 쌓입니다.
2. `CALL sp_dispatch_ready_orders(n)` 실행 시 프로시저가 큐를 순회합니다.
3. 각 행마다 `lambda_async` 호출 후 상태를 `SENT`로 갱신합니다.
4. 마지막에 이번 배치에서 몇 건 전송했는지 반환합니다.

트리거 없이 배치 타이밍(수동 실행, 스케줄러, 배치 잡)을 제어하고 싶을 때 사용하는 패턴입니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. `CALL sp_dispatch_ready_orders(10);` 실행
4. 큐 테이블 상태와 Lambda 로그 확인

---

## 기대 결과

- READY 데이터가 Lambda로 전송된 뒤 `SENT`로 변경
- 결과셋의 `dispatched_count`가 실제 전송 건수와 일치

---

## 자주 실패하는 포인트

- 커서 종료 핸들러(`NOT FOUND`) 누락
- 전송 성공 후 상태 업데이트 누락으로 중복 전송 발생
