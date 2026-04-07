# End-to-End 설정 체크리스트 (Aurora MySQL → Lambda)

> 목표: 블로그 독자가 그대로 따라 하며 "Aurora SQL에서 Lambda 호출"까지 확인

## 0. 사전 조건

- Aurora MySQL 클러스터 준비 (v2 또는 v3)
- 호출 대상 Lambda 함수 준비
- AWS CLI 권한( IAM / RDS / Lambda / VPC 조회 및 수정 )
- 클러스터 파라미터 그룹 수정 가능 상태

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Lambda.html

---

## 1. Lambda Invoke 정책 생성

최소 권한 원칙으로 특정 함수 ARN만 허용합니다.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowInvokeSpecificLambda",
      "Effect": "Allow",
      "Action": "lambda:InvokeFunction",
      "Resource": "arn:aws:lambda:ap-northeast-2:123456789012:function:my-function"
    }
  ]
}
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.LambdaCreatePolicy.html

---

## 2. IAM 역할 생성 및 정책 연결

신뢰 정책(AssumeRole)은 `rds.amazonaws.com` 기준으로 구성합니다.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "rds.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.CreateRole.html

---

## 3. DB 클러스터에 역할 연결 + 파라미터 설정

1) IAM 역할을 클러스터에 연결

```bash
aws rds add-role-to-db-cluster \
  --db-cluster-identifier <db-cluster-id> \
  --role-arn arn:aws:iam::<account-id>:role/<aurora-lambda-role>
```

2) 클러스터 파라미터 그룹의 `aws_default_lambda_role` 설정

```bash
aws rds modify-db-cluster-parameter-group \
  --db-cluster-parameter-group-name <cluster-parameter-group> \
  --parameters "ParameterName=aws_default_lambda_role,ParameterValue=arn:aws:iam::<account-id>:role/<aurora-lambda-role>,ApplyMethod=pending-reboot"
```

3) writer 인스턴스 재부팅(파라미터 반영)

```bash
aws rds reboot-db-instance --db-instance-identifier <writer-instance-id>
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.AddRoleToDBCluster.html

---

## 4. 네트워크 경로 확인 (Private Subnet 핵심)

Private 환경이라면 Lambda API에 도달 가능한 아웃바운드 경로가 필요합니다.

- 옵션 A: NAT Gateway
- 옵션 B: Lambda용 Interface VPC Endpoint

연결 실패 대표 오류:

```text
ERROR 1873 (HY000): Lambda API returned error: Network Connection. Unable to connect to endpoint
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.Network.html

---

## 5. DB 사용자 권한 부여

### Aurora MySQL v3

```sql
GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;
```

> v3는 Role 활성화가 세션 단위입니다. 필요 시 `activate_all_roles_on_login` 파라미터를 검토합니다.

### Aurora MySQL v2

```sql
GRANT INVOKE LAMBDA ON *.* TO 'app_user'@'%';
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html

---

## 6. SQL에서 Lambda 호출 테스트

### 동기 호출

```sql
SELECT lambda_sync(
  'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
  '{"op":"healthcheck"}'
);
```

### 비동기 호출

```sql
SELECT lambda_async(
  'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
  '{"event":"order_created","order_id":1001}'
);
```

공식 레퍼런스:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html

---

## 7. 검증 체크포인트

- [ ] IAM 정책 Resource가 와일드카드(`*`)가 아닌지
- [ ] DB 클러스터에 역할이 실제 연결되었는지
- [ ] `aws_default_lambda_role` 파라미터가 반영되었는지
- [ ] DB 사용자 권한(v2/v3 차이)이 맞는지
- [ ] Private 환경에서 NAT 또는 VPC Endpoint가 준비됐는지
- [ ] `lambda_sync`/`lambda_async` 모두 샘플 호출 성공했는지
