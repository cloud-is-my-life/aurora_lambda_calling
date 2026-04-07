# Aurora Serverless vs Provisioned 선택 가이드 (Aurora MySQL → Lambda)

질문을 먼저 정리하면, 실제 선택지는 아래와 같습니다.

- **Aurora Serverless v1**
- **Aurora Serverless v2**
- **Aurora Provisioned (일반 Aurora MySQL 호환 클러스터)**

그리고 중요한 점: **세 옵션 모두 VPC + subnet group은 필요**합니다.
즉 "Serverless냐, VPC/subnet을 파느냐"가 아니라, "어떤 Aurora 운영 모델을 선택하느냐"가 핵심입니다.

---

## 권장 결론 (블로그/학습용 기준)

**가장 추천: Provisioned Aurora MySQL**

이유:

1. 재현성이 가장 높음 (독자가 그대로 따라하기 쉬움)
2. 성능/지연이 예측 가능함 (스케일 이벤트 변수 적음)
3. Aurora→Lambda 연동의 본질(IAM, 네트워크, SQL 함수)에 집중하기 좋음

---

## 옵션별 비교

| 항목 | Serverless v1 | Serverless v2 | Provisioned |
|---|---|---|---|
| Aurora→Lambda 연동 핵심(IAM role 연결) | 제약 큼 (비권장) | 가능 | 가능 |
| `lambda_sync` / `lambda_async` 학습/실습 적합성 | 낮음 | 중간 | 높음 |
| 지연 시간 예측 가능성 | 낮음 | 중간 | 높음 |
| 튜토리얼 재현성 | 낮음 | 중간 | 높음 |
| 운영 단순성 | 중간 | 중간 | 높음 |

---

## 실무적으로 이렇게 선택하면 안전

### Provisioned를 고르는 경우

- 블로그/교육 자료 작성이 목적
- 트러블슈팅을 단순화하고 싶음
- 예측 가능한 성능이 중요함

### Serverless v2를 고르는 경우

- 실제 트래픽 변동이 크고 자동 스케일 이점이 분명함
- 팀이 Serverless 운영 특성을 이미 이해하고 있음
- 튜토리얼보다 운영 자동화/탄력성이 우선

### Serverless v1

- 신규 구축 기준으로는 권장하지 않음
- 특히 Aurora→Lambda 연동 문서화/실습에는 피하는 것이 안전

---

## 블로그 문장으로 바로 쓰기 좋은 한 줄

> "이번 글은 독자가 가장 안정적으로 재현할 수 있도록 Provisioned Aurora MySQL을 기준으로 설명하고, Serverless v2는 운영 탄력성이 더 중요한 경우의 대안으로 제시합니다."

---

## 공식 문서 근거

- Aurora MySQL에서 Lambda 호출 개요  
  https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Lambda.html
- Aurora가 Lambda에 접근하도록 권한 부여  
  https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.LambdaAccess.html
- Native 함수 (`lambda_sync`, `lambda_async`)  
  https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html
- IAM role을 DB 클러스터에 연결  
  https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.AddRoleToDBCluster.html
