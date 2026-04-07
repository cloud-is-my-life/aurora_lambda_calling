# AWS 공식 레퍼런스 정리 (Aurora MySQL → Lambda)

> 목적: "Aurora MySQL에서 Lambda 함수 사용하기" 블로그의 사실 검증 근거를 공식 문서로 고정

---

## 1) 핵심 진입 문서

### 1-1. Aurora MySQL에서 Lambda 호출 (메인)
- 제목: *Invoking a Lambda function from an Amazon Aurora MySQL DB cluster*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Lambda.html
- 왜 중요?: 전체 기능 개요, 지원 버전, 권장 방식(native function) 출발점

### 1-2. Aurora 통합 개요
- 제목: *Integrating Amazon Aurora MySQL with other AWS services*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.html
- 왜 중요?: Lambda 외의 통합 맥락(S3, SageMaker 등)까지 포함한 상위 문서

---

## 2) IAM/권한 설정 문서

### 2-1. Lambda 리소스 접근 정책 만들기
- 제목: *Creating an IAM policy to access AWS Lambda resources*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.LambdaCreatePolicy.html
- 핵심: `lambda:InvokeFunction` 최소 권한, 특정 함수 ARN으로 Resource 범위 제한

### 2-2. Aurora가 AWS 서비스에 접근하기 위한 역할 만들기
- 제목: *Creating an IAM role to allow Amazon Aurora to access AWS services*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.CreateRole.html
- 핵심: RDS가 Assume 가능한 신뢰 정책과 권한 정책 연결

### 2-3. DB 클러스터에 IAM 역할 연결
- 제목: *Associating an IAM role with an Amazon Aurora MySQL DB cluster*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.AddRoleToDBCluster.html
- 핵심:
  - 클러스터에 역할 연결
  - `aws_default_lambda_role` 클러스터 파라미터 설정
  - 파라미터 반영 시 재부팅 필요
  - 클러스터당 IAM role 수 제한(기본 5)

### 2-4. Aurora→Lambda 접근 권한 체크리스트
- 제목: *Giving Aurora access to Lambda*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.LambdaAccess.html
- 핵심: 실무에서 따라가기 좋은 5단계 요약 페이지

---

## 3) SQL 호출 방식 문서

### 3-1. Native function 호출
- 제목: *Invoking a Lambda function with an Aurora MySQL native function*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html
- 핵심:
  - `lambda_sync` (동기, RequestResponse)
  - `lambda_async` (비동기, Event)
  - 버전별 DB 권한 차이
    - Aurora MySQL v3: `GRANT AWS_LAMBDA_ACCESS`
    - Aurora MySQL v2: `GRANT INVOKE LAMBDA ON *.*`
  - 트리거에서 행 단위 호출 시 부하 주의

### 3-2. 저장 프로시저 방식 (Deprecated)
- 제목: *Invoking a Lambda function with an Aurora MySQL stored procedure (deprecated)*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.ProcLambda.html
- 핵심: 신구 버전 비교/마이그레이션 맥락에서만 언급, 신규 구현은 native function 권장

---

## 4) 네트워크 문서

### 4-1. Aurora에서 다른 AWS 서비스로 네트워크 통신 허용
- 제목: *Enabling network communication from Amazon Aurora to other AWS services*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.Network.html
- 핵심:
  - Private 서브넷 환경에서 NAT Gateway 또는 VPC Endpoint 사용
  - 네트워크 오류 메시지(`ERROR 1873 ... Network Connection`) 진단 기준

### 4-2. NAT Gateway
- 제목: *NAT gateways*
- URL: https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html
- 왜 중요?: 인터넷 경유 아웃바운드 경로가 필요한 경우의 표준 패턴

### 4-3. VPC Endpoint (PrivateLink 포함)
- 제목: *VPC endpoints*
- URL: https://docs.aws.amazon.com/vpc/latest/userguide/vpc-endpoints.html
- 왜 중요?: Lambda API를 퍼블릭 인터넷 우회 없이 접근하는 패턴 설명

### 4-4. NACL 임시 포트 규칙
- 제목: *Ephemeral ports* (NACL 문서 내)
- URL: https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html#nacl-ephemeral-ports
- 왜 중요?: SG는 stateful이지만 NACL은 stateless라 포트 규칙 누락 시 연결 실패 가능

---

## 5) 모니터링/운영 문서

### 5-1. Aurora CloudWatch 메트릭
- 제목: *Amazon Aurora metrics in Amazon CloudWatch*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/Aurora.AuroraMonitoring.Metrics.html
- 핵심: `DMLLatency`, `DMLThroughput`, `CommitLatency`, `CPUUtilization` 등으로 간접 추적

### 5-2. Lambda CloudWatch 메트릭
- 제목: *Monitoring AWS Lambda with Amazon CloudWatch metrics*
- URL: https://docs.aws.amazon.com/lambda/latest/dg/monitoring-metrics.html
- 핵심: `Invocations`, `Errors`, `Duration`, `Throttles`를 Aurora 호출량과 함께 봐야 함

### 5-3. RDS/Aurora 서비스 한도
- 제목: *Amazon RDS endpoints and quotas*
- URL: https://docs.aws.amazon.com/general/latest/gr/rds-service.html#limits_rds
- 핵심: 클러스터당 연결 가능한 IAM role 수(기본 5) 등 설계 제약 확인

---

## 6) 권장/베스트 프랙티스 참고

### 6-1. Aurora MySQL 기능 권장사항
- 제목: *Recommendations for MySQL features in Aurora MySQL*
- URL: https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.BestPractices.FeatureRecommendations.html
- 핵심: native function 기반 Lambda 호출 권장 맥락

---

## 7) 블로그에 명시하면 좋은 "문서 공백" 포인트

아래 항목은 공식 문서에서 구체 수치/정확한 동작을 강하게 명시하지 않는 경우가 있어, 블로그에서 "테스트로 검증 필요"라고 선 긋는 것이 안전합니다.

- `lambda_sync` 호출 시 Aurora 쪽 별도 타임아웃 상한(명확 수치)
- Aurora 측 재시도(retry) 정책의 세부 조건
- Aurora 전용 "Lambda 호출 횟수" 단일 메트릭

> 원칙: 명시되지 않은 내용은 단정하지 않고, 실험 결과를 별도 섹션으로 분리
