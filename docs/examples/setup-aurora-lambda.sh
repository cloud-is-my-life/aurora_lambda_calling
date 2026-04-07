#!/usr/bin/env bash
set -euo pipefail

: "${DB_CLUSTER_ID:?DB_CLUSTER_ID is required}"
: "${DB_CLUSTER_PARAMETER_GROUP:?DB_CLUSTER_PARAMETER_GROUP is required}"
: "${WRITER_DB_INSTANCE_ID:?WRITER_DB_INSTANCE_ID is required}"
: "${LAMBDA_FUNCTION_ARN:?LAMBDA_FUNCTION_ARN is required}"

AWS_REGION="${AWS_REGION:-ap-northeast-2}"
ROLE_NAME="${ROLE_NAME:-aurora-invoke-lambda-role}"
POLICY_NAME="${POLICY_NAME:-aurora-invoke-lambda-policy}"

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

echo "[1/8] Checking Aurora engine mode..."
ENGINE_MODE=$(aws rds describe-db-clusters \
  --region "$AWS_REGION" \
  --db-cluster-identifier "$DB_CLUSTER_ID" \
  --query 'DBClusters[0].EngineMode' \
  --output text)

if [[ "$ENGINE_MODE" == "serverless" ]]; then
  echo "ERROR: Aurora Serverless v1 cluster cannot associate IAM roles for this integration."
  exit 1
fi

echo "[2/8] Writing least-privilege invoke policy..."
cat > "$WORKDIR/policy.json" <<JSON
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowInvokeSpecificLambda",
      "Effect": "Allow",
      "Action": "lambda:InvokeFunction",
      "Resource": "${LAMBDA_FUNCTION_ARN}"
    }
  ]
}
JSON

echo "[3/8] Ensuring IAM policy exists..."
POLICY_ARN=$(aws iam list-policies \
  --scope Local \
  --query "Policies[?PolicyName=='${POLICY_NAME}'].Arn | [0]" \
  --output text)

if [[ "$POLICY_ARN" == "None" ]]; then
  POLICY_ARN=$(aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document "file://$WORKDIR/policy.json" \
    --query 'Policy.Arn' \
    --output text)
  echo "Created policy: $POLICY_ARN"
else
  echo "Policy already exists: $POLICY_ARN"
fi

echo "[4/8] Writing trust policy for RDS..."
cat > "$WORKDIR/trust.json" <<'JSON'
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
JSON

echo "[5/8] Ensuring IAM role exists and policy attached..."
if ! aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document "file://$WORKDIR/trust.json" >/dev/null
  echo "Created role: $ROLE_NAME"
else
  echo "Role already exists: $ROLE_NAME"
fi

aws iam attach-role-policy \
  --role-name "$ROLE_NAME" \
  --policy-arn "$POLICY_ARN" >/dev/null

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

echo "[6/8] Associating IAM role with DB cluster if needed..."
ASSOCIATED_COUNT=$(aws rds describe-db-clusters \
  --region "$AWS_REGION" \
  --db-cluster-identifier "$DB_CLUSTER_ID" \
  --query "DBClusters[0].AssociatedRoles[?RoleArn=='${ROLE_ARN}'] | length(@)" \
  --output text)

if [[ "$ASSOCIATED_COUNT" == "0" ]]; then
  aws rds add-role-to-db-cluster \
    --region "$AWS_REGION" \
    --db-cluster-identifier "$DB_CLUSTER_ID" \
    --role-arn "$ROLE_ARN"
  echo "Associated role with cluster: $ROLE_ARN"
else
  echo "Role already associated with cluster: $ROLE_ARN"
fi

echo "[7/8] Setting aws_default_lambda_role parameter..."
aws rds modify-db-cluster-parameter-group \
  --region "$AWS_REGION" \
  --db-cluster-parameter-group-name "$DB_CLUSTER_PARAMETER_GROUP" \
  --parameters "ParameterName=aws_default_lambda_role,ParameterValue=${ROLE_ARN},ApplyMethod=pending-reboot"

echo "[8/8] Rebooting writer instance to apply pending-reboot parameters..."
aws rds reboot-db-instance \
  --region "$AWS_REGION" \
  --db-instance-identifier "$WRITER_DB_INSTANCE_ID"

cat <<EOF

Done.

Next SQL steps:
1) Aurora MySQL v3:
   GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
   SET ROLE AWS_LAMBDA_ACCESS;

2) Test:
   SELECT lambda_sync('${LAMBDA_FUNCTION_ARN}', '{"op":"healthcheck"}');

Official references:
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.LambdaAccess.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.NativeLambda.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Integrating.Authorizing.IAM.AddRoleToDBCluster.html
EOF
