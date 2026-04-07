# Aurora MySQL ↔ Lambda 예제 모음

이 디렉토리는 **Aurora MySQL에서 Lambda를 호출하는 실전 시나리오**를 모아둔 카탈로그입니다.

핵심 목적:

- 트리거 + `lambda_async`/`lambda_sync` 패턴을 빠르게 비교
- 채점/과제에서 자주 나오는 유형을 바로 재현
- 각 예제를 독립적으로 실행해 동작 증적(로그/응답) 확보

---

## 디렉토리 구성

- `examples/1_insert_async_order_created/`
- `examples/2_update_async_status_transition/`
- `examples/3_sync_validation_before_insert/`
- `examples/4_async_audit_profile_update/`
- `examples/5_async_outbox_dispatch/`
- `examples/6_async_low_stock_alert/`
- `examples/7_async_user_signup_welcome/`
- `examples/8_proc_async_order_event/`
- `examples/9_proc_sync_signup_gate/`
- `examples/10_proc_batch_async_dispatch/`

각 폴더 공통 파일:

- `README.md`: 시나리오 설명 + 채점 포인트
- `example.sql`: 테이블/트리거/테스트 DML 쿼리
- `lambda_function.py`: 대응 Lambda 함수 예시

---

## 사전 준비

1. Aurora MySQL 클러스터에서 Lambda 연동이 이미 설정되어 있어야 합니다.
   - IAM role 연결
   - `aws_default_lambda_role` 파라미터 설정
   - DB 사용자 권한(`AWS_LAMBDA_ACCESS` 또는 `INVOKE LAMBDA`)
2. 테스트용 Lambda 함수가 배포되어 있어야 합니다.
3. SQL 파일의 Lambda ARN을 실제 값으로 교체해야 합니다.

예시 교체 값:

```text
arn:aws:lambda:ap-northeast-2:123456789012:function:my-function
```

---

## 공통 실행 순서

각 예제는 아래 순서로 실행하면 됩니다.

1. 해당 폴더의 `example.sql` 열기
2. Lambda ARN을 실제 함수 ARN으로 교체
3. Aurora writer에 접속해서 SQL 실행
4. SQL 마지막의 테스트 쿼리(`INSERT`/`UPDATE`)로 트리거 발동
5. CloudWatch Logs에서 Lambda 호출 로그 확인

---

## 예제별 요약

### 1) insert_async_order_created

- 유형: `AFTER INSERT` + `lambda_async`
- 목적: 가장 기본적인 주문 생성 이벤트 발행 패턴
- 채점 포인트: 트리거 존재, payload에 `order_id` 포함

### 2) update_async_status_transition

- 유형: `AFTER UPDATE` + 전이 조건(`OLD`/`NEW`) + `lambda_async`
- 목적: 상태 전이 시점(예: `PENDING -> PAID`)에만 호출
- 채점 포인트: 중복 호출 방지 조건 구현

### 3) sync_validation_before_insert

- 유형: `BEFORE INSERT` + `lambda_sync` + `SIGNAL`
- 목적: 삽입 전 외부 검증 결과로 허용/차단
- 채점 포인트: `allow` 값 파싱 후 차단 로직 동작

### 4) async_audit_profile_update

- 유형: `AFTER UPDATE` + `lambda_async`
- 목적: 변경 전/후 값 감사 이벤트 발행
- 채점 포인트: payload에 `OLD`/`NEW` 값 모두 포함

### 5) async_outbox_dispatch

- 유형: 비즈니스 테이블 트리거 + outbox 트리거 + `lambda_async`
- 목적: outbox 패턴으로 외부 연동 분리
- 채점 포인트: outbox insert와 Lambda dispatch 단계 분리

### 6) async_low_stock_alert

- 유형: `AFTER UPDATE` + 임계치 교차 조건 + `lambda_async`
- 목적: 재고 임계치 하락 시에만 알림
- 채점 포인트: 노이즈 방지 조건(`OLD >= threshold`, `NEW < threshold`)

### 7) async_user_signup_welcome

- 유형: `AFTER INSERT` + 조건부 호출 + `lambda_async`
- 목적: 마케팅 동의 사용자에 대해서만 웰컴 이벤트 발행
- 채점 포인트: `marketing_opt_in = 1` 조건 처리

### 8) proc_async_order_event

- 유형: 프로시저 래핑 + `lambda_async`
- 목적: 트리거 없이 `CALL` 기반 이벤트 발행
- 채점 포인트: `CREATE PROCEDURE` + payload 전달 정확성

### 9) proc_sync_signup_gate

- 유형: 프로시저 래핑 + `lambda_sync` + `SIGNAL`
- 목적: 가입 검증/차단 로직을 프로시저 계층에 집중
- 채점 포인트: OUT 파라미터 처리, 실패 시 차단 동작

### 10) proc_batch_async_dispatch

- 유형: 커서 기반 배치 프로시저 + `lambda_async`
- 목적: 큐 테이블 READY 항목을 배치 단위로 전송
- 채점 포인트: 루프/종료 핸들러/상태 전이(`READY -> SENT`) 구현

---

## 채점/검증 시 권장 체크

1. 트리거 정의 존재 여부 (`information_schema.TRIGGERS`)
2. 트리거 본문에 `lambda_sync`/`lambda_async` 호출 여부
3. 테스트 DML 1건 실행 후 Lambda 로그 증적 존재 여부
4. 조건부 트리거는 불필요 호출이 없는지(전이 조건 검증)

---

## 자주 실패하는 포인트

- ARN 미교체 (샘플 ARN 그대로 실행)
- DB 사용자 권한 누락
- VPCE/NAT 네트워크 경로 누락 (`ERROR 1873`)
- `lambda_sync`를 고TPS 경로에 과도하게 사용

---

## 참고

- 기본 설정/권한 절차: `../docs/02-end-to-end-setup.md`
- 운영/장애 대응: `../docs/03-troubleshooting-observability.md`
