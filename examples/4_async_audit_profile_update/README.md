# 4_async_audit_profile_update

- `example.sql`: 프로필 UPDATE 시 변경 내역을 `lambda_async`로 감사 로그 이벤트 발행
- `lambda_function.py`: 감사 이벤트를 수신해 구조화된 로그를 반환

채점 포인트:

- `AFTER UPDATE` 트리거 정상 구성
- payload에 `OLD`, `NEW` 값 모두 포함
- 감사/추적 시나리오에 맞는 이벤트 구조

---

## 이 예제가 어떻게 작동하는가

1. `user_profiles` 레코드가 업데이트됩니다.
2. 트리거가 `OLD`와 `NEW` 값을 비교 가능한 형태로 payload에 담습니다.
3. `lambda_async`가 감사 이벤트를 비동기로 전달합니다.
4. Lambda는 변경 전/후 값을 구조화해 로그로 남깁니다.

이 패턴은 개인정보/설정 변경 이력 추적, 보안 감사에 자주 사용됩니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. 샘플 `UPDATE user_profiles ...` 실행
4. Lambda 로그에서 `changes.nickname`, `changes.phone` 확인

---

## 기대 결과

- 이벤트에 `old_nickname/new_nickname`, `old_phone/new_phone` 값 포함
- 감사 추적에 필요한 user_id, updated_at 포함

---

## 자주 실패하는 포인트

- `OLD` 값 누락으로 변경 이력의 증거력이 떨어짐
- 개인정보 필드 과다 전송(최소 필드 원칙 위반)
