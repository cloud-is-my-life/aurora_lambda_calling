#!/bin/bash
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-northeast-2}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

info()    { echo -e "${CYAN}ℹ  $1${NC}" >&2; }
success() { echo -e "${GREEN}✅ $1${NC}" >&2; }
warn()    { echo -e "${YELLOW}⚠  $1${NC}" >&2; }
error()   { echo -e "${RED}❌ $1${NC}" >&2; exit 1; }
header()  { echo -e "\n${BOLD}━━━ $1 ━━━${NC}" >&2; }
dim()     { echo -e "${DIM}   $1${NC}" >&2; }

ask() {
  local var=$1 prompt=$2 default=$3 input
  if [[ -n "$default" ]]; then
    read -rp "$(echo -e "  ${CYAN}›${NC} $prompt ${DIM}[${default}]${NC}: ")" input
    eval "$var=\"${input:-$default}\""
  else
    while true; do
      read -rp "$(echo -e "  ${CYAN}›${NC} $prompt: ")" input
      [[ -n "$input" ]] && break
      warn "값을 입력해주세요."
    done
    eval "$var=\"$input\""
  fi
}

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

echo -e "\n${BOLD}╔══════════════════════════════════════════════════════╗"
echo -e "║   Aurora ↔ Lambda IAM Role/Policy 생성              ║"
echo -e "╚══════════════════════════════════════════════════════╝${NC}"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
info "Account: $ACCOUNT_ID / Region: $REGION"

# ─── Role 1: Aurora → Lambda 호출용 ───

header "Role 1: Aurora 서비스 role (Aurora가 Lambda를 호출하기 위한 role)"
dim "trust: rds.amazonaws.com / policy: lambda:InvokeFunction"

ask AURORA_ROLE_NAME   "Role 이름"   "AuroraInvokeLambdaRole"
ask AURORA_POLICY_NAME "Policy 이름" "AuroraInvokeLambdaPolicy"

AURORA_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${AURORA_ROLE_NAME}"

# ─── Role 2: Lambda 실행용 ───

header "Role 2: Lambda 실행 role (Lambda 함수가 실행될 때 사용하는 role)"
dim "trust: lambda.amazonaws.com / policy: 기본 실행 권한(CloudWatch Logs)"

ask LAMBDA_ROLE_NAME   "Role 이름"   "LambdaExecutionRole"
ask LAMBDA_POLICY_NAME "Policy 이름" "LambdaBasicExecutionPolicy"

LAMBDA_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${LAMBDA_ROLE_NAME}"

# ─── 요약 ───

header "설정 요약"
echo -e "  ${BOLD}[Aurora 서비스 role]${NC}"
echo -e "    Role:   $AURORA_ROLE_NAME"
echo -e "    Policy: $AURORA_POLICY_NAME"
echo -e "    Trust:  rds.amazonaws.com"
echo -e "    Action: lambda:InvokeFunction (all functions)"
echo ""
echo -e "  ${BOLD}[Lambda 실행 role]${NC}"
echo -e "    Role:   $LAMBDA_ROLE_NAME"
echo -e "    Policy: $LAMBDA_POLICY_NAME"
echo -e "    Trust:  lambda.amazonaws.com"
echo -e "    Action: logs:CreateLogGroup, logs:CreateLogStream, logs:PutLogEvents"

echo ""
read -rp "$(echo -e "${CYAN}?${NC} 위 설정으로 생성할까요? (y/N): ")" CONFIRM
if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
  echo "취소됨."
  exit 0
fi

# ─── Role 1 생성 ───

header "1/4 Aurora 서비스 role 생성"

cat > "$WORKDIR/aurora-trust.json" <<'JSON'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Service": "rds.amazonaws.com" },
    "Action": "sts:AssumeRole"
  }]
}
JSON

if aws iam get-role --role-name "$AURORA_ROLE_NAME" > /dev/null 2>&1; then
  warn "이미 존재 → 재사용: $AURORA_ROLE_NAME"
else
  aws iam create-role \
    --role-name "$AURORA_ROLE_NAME" \
    --assume-role-policy-document "file://$WORKDIR/aurora-trust.json" \
    --description "Allows Aurora to invoke Lambda functions" \
    > /dev/null
  success "Role 생성: $AURORA_ROLE_NAME"
fi

header "2/4 Aurora invoke policy 생성 및 연결"

cat > "$WORKDIR/aurora-invoke-policy.json" <<JSON
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "AllowInvokeAllLambda",
    "Effect": "Allow",
    "Action": "lambda:InvokeFunction",
    "Resource": "arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:*"
  }]
}
JSON

AURORA_POLICY_ARN=$(aws iam list-policies \
  --scope Local \
  --query "Policies[?PolicyName=='${AURORA_POLICY_NAME}'].Arn | [0]" \
  --output text)

if [[ "$AURORA_POLICY_ARN" != "None" && -n "$AURORA_POLICY_ARN" ]]; then
  warn "이미 존재 → 재사용: $AURORA_POLICY_NAME ($AURORA_POLICY_ARN)"
else
  AURORA_POLICY_ARN=$(aws iam create-policy \
    --policy-name "$AURORA_POLICY_NAME" \
    --policy-document "file://$WORKDIR/aurora-invoke-policy.json" \
    --query 'Policy.Arn' --output text)
  success "Policy 생성: $AURORA_POLICY_NAME ($AURORA_POLICY_ARN)"
fi

aws iam attach-role-policy \
  --role-name "$AURORA_ROLE_NAME" \
  --policy-arn "$AURORA_POLICY_ARN" > /dev/null 2>&1 \
  && success "Policy 연결: $AURORA_ROLE_NAME ← $AURORA_POLICY_NAME" \
  || warn "이미 연결됨 (스킵)"

# ─── Role 2 생성 ───

header "3/4 Lambda 실행 role 생성"

cat > "$WORKDIR/lambda-trust.json" <<'JSON'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Service": "lambda.amazonaws.com" },
    "Action": "sts:AssumeRole"
  }]
}
JSON

if aws iam get-role --role-name "$LAMBDA_ROLE_NAME" > /dev/null 2>&1; then
  warn "이미 존재 → 재사용: $LAMBDA_ROLE_NAME"
else
  aws iam create-role \
    --role-name "$LAMBDA_ROLE_NAME" \
    --assume-role-policy-document "file://$WORKDIR/lambda-trust.json" \
    --description "Execution role for Lambda functions invoked by Aurora" \
    > /dev/null
  success "Role 생성: $LAMBDA_ROLE_NAME"
fi

header "4/4 Lambda 실행 policy 생성 및 연결"

cat > "$WORKDIR/lambda-exec-policy.json" <<JSON
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "AllowCloudWatchLogs",
    "Effect": "Allow",
    "Action": [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ],
    "Resource": "arn:aws:logs:${REGION}:${ACCOUNT_ID}:*"
  }]
}
JSON

LAMBDA_POLICY_ARN=$(aws iam list-policies \
  --scope Local \
  --query "Policies[?PolicyName=='${LAMBDA_POLICY_NAME}'].Arn | [0]" \
  --output text)

if [[ "$LAMBDA_POLICY_ARN" != "None" && -n "$LAMBDA_POLICY_ARN" ]]; then
  warn "이미 존재 → 재사용: $LAMBDA_POLICY_NAME ($LAMBDA_POLICY_ARN)"
else
  LAMBDA_POLICY_ARN=$(aws iam create-policy \
    --policy-name "$LAMBDA_POLICY_NAME" \
    --policy-document "file://$WORKDIR/lambda-exec-policy.json" \
    --query 'Policy.Arn' --output text)
  success "Policy 생성: $LAMBDA_POLICY_NAME ($LAMBDA_POLICY_ARN)"
fi

aws iam attach-role-policy \
  --role-name "$LAMBDA_ROLE_NAME" \
  --policy-arn "$LAMBDA_POLICY_ARN" > /dev/null 2>&1 \
  && success "Policy 연결: $LAMBDA_ROLE_NAME ← $LAMBDA_POLICY_NAME" \
  || warn "이미 연결됨 (스킵)"

# ─── 완료 ───

header "완료"
echo -e "\n${BOLD}[ Aurora 서비스 role ]${NC}"
printf "  %-12s %s\n" "Role ARN" "$AURORA_ROLE_ARN"
printf "  %-12s %s\n" "Policy ARN" "$AURORA_POLICY_ARN"

echo -e "\n${BOLD}[ Lambda 실행 role ]${NC}"
printf "  %-12s %s\n" "Role ARN" "$LAMBDA_ROLE_ARN"
printf "  %-12s %s\n" "Policy ARN" "$LAMBDA_POLICY_ARN"

echo -e "\n${BOLD}다음 단계:${NC}"
echo -e "  1) Aurora 클러스터에 role 연결:"
echo -e "     ${DIM}aws rds add-role-to-db-cluster --db-cluster-identifier <cluster> --role-arn $AURORA_ROLE_ARN${NC}"
echo -e "  2) 파라미터 그룹에 role 지정:"
echo -e "     ${DIM}aws rds modify-db-cluster-parameter-group --db-cluster-parameter-group-name <pg> --parameters \"ParameterName=aws_default_lambda_role,ParameterValue=$AURORA_ROLE_ARN,ApplyMethod=immediate\"${NC}"
echo -e "  3) DB 유저 권한 부여:"
echo -e "     ${DIM}GRANT AWS_LAMBDA_ACCESS TO 'user'@'%';  -- Aurora MySQL v3${NC}"
echo ""
success "IAM Role/Policy 생성 완료"
