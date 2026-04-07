# 7_async_user_signup_welcome

- `example.sql`: 회원가입 INSERT 후 마케팅 동의 사용자에 한해 `lambda_async` 호출
- `lambda_function.py`: 웰컴 메시지 발송 대상 payload를 반환

채점 포인트:

- 가입 이벤트 기반 트리거 구현
- 조건부 호출(`marketing_opt_in = 1`) 처리
- 사용자 속성(locale/email) 전달 확인

---

## 이 예제가 어떻게 작동하는가

1. `users` 테이블에 신규 가입 데이터가 INSERT 됩니다.
2. 트리거는 `marketing_opt_in = 1`인 경우만 Lambda를 호출합니다.
3. Lambda는 `email`, `locale`을 바탕으로 웰컴 메시지 템플릿 선택 로직에 전달할 payload를 만듭니다.

마케팅 동의 여부를 DB 레벨에서 한 번 더 강제해 이벤트 오발송을 줄이는 패턴입니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. `marketing_opt_in = 1`/`0` 케이스 각각 INSERT 테스트
4. 동의 사용자 케이스만 Lambda 로그에 찍히는지 확인

---

## 기대 결과

- 동의 사용자: Lambda 호출 발생
- 비동의 사용자: 트리거는 동작하지만 Lambda 호출 없음

---

## 자주 실패하는 포인트

- 조건문 누락으로 모든 가입자에게 메시지 발송
- locale/email 필드 누락으로 템플릿 분기 실패
