#!/usr/bin/env bash
# Creates the S3 bucket that stores the Terraform state, and writes terraform/backend.hcl.
# The bucket is versioned (old states can be recovered), encrypted and private.
# It is created once, OUTSIDE Terraform, because Terraform cannot store its state
# in a bucket that it has not created yet. "terraform destroy" does not touch it.
set -euo pipefail

REGION="${AWS_REGION:-ap-south-1}"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="techfest-tfstate-${ACCOUNT}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Bucket $BUCKET already exists."
else
  echo "Creating bucket $BUCKET in $REGION ..."
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration "LocationConstraint=$REGION" >/dev/null
  fi
fi

aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$BUCKET" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --bucket "$BUCKET" \
  --tagging 'TagSet=[{Key=Project,Value=techfest},{Key=ManagedBy,Value=script}]'

cat > "$ROOT/terraform/backend.hcl" <<HCL
bucket = "$BUCKET"
region = "$REGION"
HCL

echo
echo "Bucket:   $BUCKET"
echo "Versioning: $(aws s3api get-bucket-versioning --bucket "$BUCKET" --query Status --output text)"
echo "Wrote:    terraform/backend.hcl"
