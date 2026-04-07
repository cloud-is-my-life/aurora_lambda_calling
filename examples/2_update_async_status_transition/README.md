# 2_update_async_status_transition

- `example.sql`: 주문 상태가 `PENDING -> PAID`로 바뀔 때만 `lambda_async` 호출
- `lambda_function.py`: 상태 전이 이벤트를 받아 후처리 대상 여부 반환

채점 포인트:

- `AFTER UPDATE` 트리거 존재
- `OLD.status`와 `NEW.status` 비교로 중복 호출 방지
- `PAID` 전이 1회에 대해서만 이벤트 발생

---

## 이 예제가 어떻게 작동하는가

1. `order_payments` 레코드가 UPDATE 됩니다.
2. 트리거는 `NEW.status = 'PAID'` 이고 `OLD.status <> 'PAID'`일 때만 실행됩니다.
3. 조건을 만족하면 `lambda_async`로 `payment_confirmed` 이벤트를 전달합니다.

핵심은 "상태 전이"를 기준으로 호출해서, 같은 `PAID` 상태를 여러 번 저장할 때 중복 호출을 막는 것입니다.

---

## 실행 절차

1. Lambda ARN을 실제 ARN으로 교체
2. SQL 실행 후 `INSERT`로 초기 상태(`PENDING`) 데이터 생성
3. `UPDATE ... SET status = 'PAID'` 실행
4. Lambda 로그에서 이벤트 수신 확인

---

## 기대 결과

- `PENDING -> PAID` 첫 전이에서만 Lambda 호출
- 이후 `PAID -> PAID` 업데이트에서는 호출되지 않음

---

## 자주 실패하는 포인트

- 조건문 없이 UPDATE마다 호출하도록 구현
- `OLD/NEW` 필드명을 혼동해 전이 검증이 깨짐
