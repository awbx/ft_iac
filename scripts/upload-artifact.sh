#!/usr/bin/env bash
#
# Build the web-app and upload the artifact to the S3 bucket created by Terraform.
# Run this once after `terraform apply` and again whenever the app changes.
#
# Usage: ./scripts/upload-artifact.sh

set -euo pipefail

cd "$(dirname "$0")/.."

BUCKET=$(cd infra && terraform output -raw primary_artifact_bucket)

echo "==> building web-app"
cd web-app
pnpm install --frozen-lockfile
pnpm run build

echo "==> packaging"
TARBALL=$(mktemp -t web-app.XXXXXX.tgz)
tar -czf "${TARBALL}" \
  --exclude='node_modules/.cache' \
  --exclude='.git' \
  -C "$(pwd)" \
  package.json pnpm-lock.yaml dist src/views

echo "==> uploading to s3://${BUCKET}/web-app.tgz"
aws s3 cp "${TARBALL}" "s3://${BUCKET}/web-app.tgz"
rm -f "${TARBALL}"

echo "==> done. Trigger ASG instance refresh to pick up the new artifact:"
echo "    aws autoscaling start-instance-refresh --auto-scaling-group-name <ASG_NAME>"
