# 6_async_low_stock_alert

- `example.sql`: 재고가 임계치 아래로 내려갈 때만 `lambda_async` 호출
- `lambda_function.py`: low stock 알림 이벤트를 수신해 알림 payload를 반환

채점 포인트:

- 임계치 교차 조건(`OLD.qty >= threshold` and `NEW.qty < threshold`) 구현
- 노이즈 알림 방지 패턴 반영
- 재고 이벤트 payload 구성 정확성

---

## 이 예제가 어떻게 작동하는가

1. `inventory.qty` 업데이트가 발생합니다.
2. 트리거는 "임계치 위 → 임계치 아래"로 내려오는 순간만 감지합니다.
3. 조건 만족 시에만 `lambda_async`로 `inventory_low_stock` 이벤트를 보냅니다.

이 조건이 없으면 재고가 이미 부족한 상태에서 UPDATE가 계속 일어날 때 알림이 폭주합니다.

---

## 실행 절차

1. ARN 교체
2. SQL 실행
3. `qty`를 threshold 아래로 낮추는 UPDATE 실행
4. Lambda 로그에서 low stock 이벤트 확인

---

## 기대 결과

- `20 -> 8`처럼 임계치 교차 시점에서 1회 호출
- 임계치 이하 상태의 반복 UPDATE는 호출 억제

---

## 자주 실패하는 포인트

- 단순 `NEW.qty < threshold`만 체크해서 중복 알림 발생
- threshold를 row별 값이 아닌 고정 상수로 박아 유연성 저하
