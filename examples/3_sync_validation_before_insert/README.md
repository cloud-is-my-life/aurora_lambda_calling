# 3_sync_validation_before_insert

- `example.sql`: 가입 데이터를 `BEFORE INSERT`에서 `lambda_sync`로 검증
- `lambda_function.py`: 이메일 도메인 정책에 따라 `allow`를 반환

채점 포인트:

- `BEFORE INSERT` 트리거에서 동기 호출 수행
- `allow != true`면 `SIGNAL SQLSTATE '45000'`로 삽입 차단
- 비즈니스 검증 시나리오에서 `lambda_sync` 사용 예시

---

## 이 예제가 어떻게 작동하는가

1. `user_signups` INSERT 전에 `BEFORE INSERT` 트리거가 실행됩니다.
2. 트리거는 `lambda_sync`로 검증 Lambda를 동기 호출합니다.
3. Lambda 응답 JSON의 `allow` 값을 파싱합니다.
4. `allow != true`면 `SIGNAL SQLSTATE '45000'`로 INSERT를 실패시킵니다.

이 패턴은 "DB 쓰기 자체를 막아야 하는 정책 검증"에 사용합니다.

---

## 실행 절차

1. Lambda ARN 교체
2. SQL 실행
3. 허용 이메일/차단 이메일 케이스 각각 테스트

예: 차단 도메인 테스트

```sql
INSERT INTO user_signups (id, email) VALUES (3002, 'abc@mailinator.com');
```

---

## 기대 결과

- 허용 도메인: INSERT 성공
- 차단 도메인: `Signup blocked by Lambda validator` 에러로 INSERT 실패

---

## 자주 실패하는 포인트

- `lambda_sync` 응답 본문(JSON) 파싱 실수
- 문자열 비교(`'true'`)와 boolean 비교를 혼동
- 고TPS 경로에 동기 검증을 과도하게 적용
