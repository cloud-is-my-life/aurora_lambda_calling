# 1_insert_async_order_created

- `example.sql`: 주문 INSERT 시 `lambda_async`를 호출하는 가장 기본 패턴
- `lambda_function.py`: 주문 생성 이벤트를 받아 로그/응답으로 반환하는 Lambda

채점 포인트:

- `AFTER INSERT` 트리거 존재
- `lambda_async` 호출 payload에 `order_id` 포함
- 테스트 INSERT 1건으로 호출 증적 확인 가능

---

## 이 예제가 어떻게 작동하는가

1. `orders` 테이블에 신규 주문이 INSERT 됩니다.
2. `trg_orders_after_insert` 트리거가 즉시 실행됩니다.
3. 트리거 내부에서 `lambda_async(...)`를 호출해 Lambda로 이벤트를 전달합니다.
4. Lambda는 `order_created` 이벤트를 수신하고 JSON 응답을 반환합니다.

`lambda_async`는 비동기 호출이기 때문에 DB 트랜잭션을 오래 붙잡지 않고 빠르게 이벤트를 넘기는 데 유리합니다.

---

## 실행 절차

1. `example.sql` 안의 Lambda ARN을 실제 값으로 변경
2. Aurora writer에 접속해서 SQL 전체 실행
3. 마지막 `INSERT INTO orders ...` 실행 확인
4. CloudWatch Logs에서 Lambda 로그 확인

---

## 기대 결과

- SQL 에러 없이 INSERT가 성공
- Lambda 로그에 `event=order_created`, `order_id=1001`가 확인

---

## 자주 실패하는 포인트

- 샘플 ARN 미교체
- DB 계정에 `AWS_LAMBDA_ACCESS` 권한 미부여
- VPCE/NAT 경로 누락으로 `ERROR 1873` 발생
