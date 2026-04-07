# 운영/장애 대응 가이드 (Aurora MySQL → Lambda)

## 1) 자주 보는 오류와 원인

| 증상/오류 | 가능 원인 | 확인 포인트 |
|---|---|---|
| `ERROR 1873 ... Network Connection` | Lambda API endpoint로 아웃바운드 경로 없음 | NAT 또는 Lambda용 Interface VPC Endpoint 구성 여부 |
| `Access denied ... Invoke Lambda privilege` | DB 사용자 권한 미부여/role 미활성화 | v3: `AWS_LAMBDA_ACCESS`, v2: `INVOKE LAMBDA` |
| `lambda_sync`가 느리거나 블로킹 | Lambda 실행 시간이 길거나 트리거에서 동기 호출 | 동기 호출을 비동기로 전환 가능한지 검토 |
| 호출량 급증/쓰로틀 | 테이블 트리거의 행 단위 호출 폭증 | write-heavy 테이블에서 `lambda_async` + 백프레셔 설계 |

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.Network.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html

---

## 2) 네트워크 점검 루틴 (Private Subnet)

1. Aurora 서브넷 라우팅에서 외부/엔드포인트 경로 확인
2. Lambda Interface Endpoint 사용 시 SG/NACL 규칙 확인
3. NACL 사용 시 ephemeral port(1024-65535) 규칙 확인
4. 실패 시 SQL 에러와 VPC Flow Logs/라우팅을 함께 확인

공식 레퍼런스:
- https://docs.aws.amazon.com/vpc/latest/userguide/vpc-endpoints.html
- https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html
- https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html#nacl-ephemeral-ports

---

## 3) IAM 보안 체크리스트

- [ ] `lambda:InvokeFunction`만 허용했는가
- [ ] `Resource`를 함수 ARN 단위로 제한했는가
- [ ] 클러스터 파라미터 `aws_default_lambda_role`가 정확한가
- [ ] 클러스터 연결 역할 수(기본 5) 한도에 걸리지 않는가

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.LambdaCreatePolicy.html
- https://docs.aws.amazon.com/general/latest/gr/rds-service.html#limits_rds

---

## 4) 모니터링 관점

Aurora에서 Lambda 호출 전용 단일 메트릭이 부족하므로, 아래 조합으로 관찰합니다.

### Aurora (AWS/RDS)
- `DMLLatency`
- `DMLThroughput`
- `CommitLatency`
- `CPUUtilization`
- `DatabaseConnections`

### Lambda (AWS/Lambda)
- `Invocations`
- `Errors`
- `Duration`
- `Throttles`

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/Aurora.AuroraMonitoring.Metrics.html
- https://docs.aws.amazon.com/lambda/latest/dg/monitoring-metrics.html

---

## 5) 블로그에 넣으면 좋은 실전 팁

- 트리거 기반 호출은 **행 단위**로 실행되므로, TPS 높은 테이블은 사전 부하 테스트 필수
- `lambda_sync`는 트랜잭션 지연을 직접 키우므로, 결과가 즉시 필요 없으면 `lambda_async` 우선
- 장애 상황 실험(네트워크 차단, 권한 제거, 쓰로틀 유도)을 재현해 "오류 메시지별 대응표"를 실어두면 실무 가치가 커짐

---

## 6) 공식 문서의 비명시 영역 (단정 금지)

아래는 공식 문서에서 세밀한 동작이 명시적이지 않아 블로그에서 단정 표현을 피해야 하는 항목입니다.

- Aurora 관점의 `lambda_sync` 내부 타임아웃 상세 수치
- Aurora 관점 자동 재시도 조건/횟수
- Aurora 전용 Lambda 호출 집계 메트릭 명칭

권장 문구:

> "AWS 공식 문서에서 상세 수치가 고정값으로 제시되지 않아, 운영 환경에서 부하/장애 테스트로 검증한 결과를 함께 사용한다."
