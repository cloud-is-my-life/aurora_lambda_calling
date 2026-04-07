# 블로그 아웃라인 (KO)

제목 후보:
- Aurora MySQL에서 Lambda 함수 호출하기: 공식 문서 기반 실전 가이드
- DB 트리거에서 서버리스 워크플로우로: Aurora MySQL + Lambda 연동

---

## 1. 문제 배경

- "DB 이벤트를 애플리케이션 서버 없이 바로 후처리하고 싶다"
- Aurora MySQL에서 Lambda를 호출하면 가능한 패턴
  - 주문 생성 후 비동기 알림
  - 감사 로그/후처리 파이프라인

핵심 메시지:

> Aurora MySQL은 native function(`lambda_sync`, `lambda_async`)으로 Lambda를 직접 호출할 수 있다.

---

## 2. 전체 아키텍처

- Aurora MySQL
- IAM Role (`aws_default_lambda_role`)
- Lambda
- VPC 네트워크 경로(NAT 또는 Lambda Interface Endpoint)

그림/도식 권장:
- DB Cluster → Lambda API endpoint → Lambda function

---

## 3. 사전 준비와 함정 포인트

1) IAM 정책 최소 권한 (`lambda:InvokeFunction`)
2) 클러스터 역할 연결 + 파라미터 설정
3) Private Subnet 네트워크 경로
4) DB 사용자 권한(v2/v3 차이)

주의 박스:

> "권한 + 파라미터 + 네트워크" 3요소 중 하나라도 빠지면 대부분 실패한다.

---

## 4. 데모: SQL에서 Lambda 호출

### 4-1. 동기 호출
- `lambda_sync` 예제
- 응답 JSON 확인

### 4-2. 비동기 호출
- `lambda_async` 예제
- 처리 지연/실패는 Lambda 로그에서 확인

### 4-3. 트리거 예제
- AFTER INSERT 트리거에서 이벤트 발행
- 고TPS 테이블 주의점(호출 폭증)

---

## 5. 운영/장애 대응

- 네트워크 실패: `ERROR 1873`
- 권한 실패: `Access denied ... Invoke Lambda privilege`
- 느린 쿼리/블로킹: 동기 호출 남용
- 모니터링: Aurora + Lambda 메트릭 동시 관찰

---

## 6. 결론

- DB에서 직접 Lambda를 호출하면 시스템 연결이 단순해진다
- 하지만 운영 품질은 IAM/네트워크/관측성 설계에 달려 있다
- 공식 문서 기반 체크리스트 + 부하 테스트 결과를 함께 제시하는 것이 가장 실용적

---

## 본문에 넣을 레퍼런스 링크 모음

- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Lambda.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.LambdaAccess.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.Network.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.LambdaCreatePolicy.html
