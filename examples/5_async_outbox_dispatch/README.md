# 5_async_outbox_dispatch

- `example.sql`: 결제 테이블과 아웃박스 테이블을 분리하고, outbox INSERT 시 `lambda_async` 호출
- `lambda_function.py`: outbox 이벤트를 받아 외부 전송 처리 상태를 반환

채점 포인트:

- 비즈니스 트리거와 외부 연동 트리거 분리
- outbox payload를 Lambda로 전달하는 구조
- 확장 가능한 이벤트 분배 패턴

---

## 이 예제가 어떻게 작동하는가

1. `payments`에 결제가 생성되면 1차 트리거가 `integration_outbox`에 이벤트를 적재합니다.
2. outbox 테이블의 INSERT를 감지하는 2차 트리거가 `lambda_async`를 호출합니다.
3. Lambda는 outbox payload를 외부 시스템 전송 대상으로 처리합니다.

핵심은 "업무 데이터 저장"과 "외부 호출"을 분리해서 장애/재처리 전략을 유연하게 가져가는 것입니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. `INSERT INTO payments ...` 실행
4. `integration_outbox` 적재 여부 확인
5. Lambda 로그에서 outbox 이벤트 수신 확인

---

## 기대 결과

- payments INSERT 시 outbox에 1건 적재
- 같은 트랜잭션 흐름에서 Lambda 비동기 호출 발생

---

## 자주 실패하는 포인트

- 비즈니스 테이블 트리거에서 직접 외부 호출만 하고 outbox를 생략
- outbox payload schema 관리가 없어 소비자 호환성 깨짐
