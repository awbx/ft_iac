#!/usr/bin/env bash
#
# Scalability test: drives sustained load against the ALB to push CPU above
# the ASG target-tracking threshold (60%) and watches the desired capacity grow.
# Demonstrates the scaling policy (subject VI.1: "scale by adjusting the number of server instances").
#
# Usage: ./scripts/load-test.sh [DURATION] [CONCURRENCY]
#   DURATION    - default 300s
#   CONCURRENCY - default 100
#
# Prerequisites: hey (https://github.com/rakyll/hey), aws cli, terraform

set -euo pipefail

DURATION="${1:-300}"
CONCURRENCY="${2:-100}"

cd "$(dirname "$0")/../infra"

ALB_DNS=$(terraform output -raw primary_alb_dns_name)
ASG_NAME=$(aws autoscaling describe-auto-scaling-groups \
  --query "AutoScalingGroups[?contains(Tags[?Key=='Name'].Value, 'app')].AutoScalingGroupName | [0]" \
  --output text)

URL="http://${ALB_DNS}/login"

echo "Driving load against ${URL}"
echo "  duration:    ${DURATION}s"
echo "  concurrency: ${CONCURRENCY}"
echo "  ASG:         ${ASG_NAME}"
echo

if ! command -v hey >/dev/null; then
  echo "hey not installed. Install: brew install hey  (or  go install github.com/rakyll/hey@latest)" >&2
  exit 1
fi

hey -z "${DURATION}s" -c "${CONCURRENCY}" "${URL}" &
HEY_PID=$!

echo "==> watching ASG capacity every 30s"
DEADLINE=$(( $(date +%s) + DURATION + 60 ))
while [ "$(date +%s)" -lt "${DEADLINE}" ]; do
  read -r DESIRED IN_SERVICE < <(aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names "${ASG_NAME}" \
    --query "AutoScalingGroups[0].[DesiredCapacity, length(Instances[?LifecycleState=='InService'])]" \
    --output text)
  TS=$(date +%H:%M:%S)
  printf "[%s] desired=%s  in_service=%s\n" "${TS}" "${DESIRED}" "${IN_SERVICE}"
  sleep 30
done

wait "${HEY_PID}" 2>/dev/null || true

echo "==> final scale-in check (sleep 5 min then re-poll)"
sleep 300
read -r DESIRED IN_SERVICE < <(aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names "${ASG_NAME}" \
  --query "AutoScalingGroups[0].[DesiredCapacity, length(Instances[?LifecycleState=='InService'])]" \
  --output text)
echo "post-quiet: desired=${DESIRED}  in_service=${IN_SERVICE}"
