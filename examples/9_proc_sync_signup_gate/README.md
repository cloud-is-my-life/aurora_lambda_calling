# 9_proc_sync_signup_gate

- `example.sql`: `lambda_sync`를 프로시저로 래핑해 가입 허용/차단을 제어하는 패턴
- `lambda_function.py`: 이메일 정책을 검사해 `allow`/`reason`을 반환

채점 포인트:

- 동기 검증을 `sp_validate_signup_sync`로 분리
- 검증 + 삽입을 `sp_insert_signup_checked`에서 일관 처리
- 실패 시 `SIGNAL`로 명확히 차단

---

## 이 예제가 어떻게 작동하는가

1. `sp_validate_signup_sync(email, OUT allow, OUT reason)`가 Lambda 동기 호출을 수행합니다.
2. `sp_insert_signup_checked`는 위 검증 프로시저를 호출합니다.
3. `allow=1`이면 INSERT, 아니면 `SIGNAL`로 실패시킵니다.

트리거 없이도 비즈니스 검증 흐름을 프로시저 계층에서 통제할 수 있습니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. 허용 이메일(`example.com`)과 차단 이메일(`mailinator.com`) 각각 `CALL sp_insert_signup_checked(...)`

---

## 기대 결과

- 허용 이메일: 정상 INSERT
- 차단 이메일: `Signup blocked by policy` 에러 발생

---

## 자주 실패하는 포인트

- Lambda 응답 JSON 파싱 경로(`$.allow`, `$.reason`) 오타
- 프로시저 OUT 파라미터 타입/초기화 누락
