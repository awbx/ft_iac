#!/usr/bin/env bash
#
# HA test: terminates a random instance from the app ASG and watches the ALB
# until it's serving 200 again. Demonstrates that the infrastructure self-heals
# (subject VI.1: "resilient to loss of a server instance").
#
# Usage: ./scripts/ha-test.sh
#
# Prerequisites:
#   - aws cli configured (env or profile) with permissions on EC2 + ASG
#   - jq, curl
#   - terraform output available from infra/ (for ALB DNS + ASG name)

set -euo pipefail

cd "$(dirname "$0")/../infra"

ALB_DNS=$(terraform output -raw primary_alb_dns_name)
ASG_NAME=$(terraform output -raw primary_asg_name 2>/dev/null || \
  aws autoscaling describe-auto-scaling-groups \
    --query "AutoScalingGroups[?contains(Tags[?Key=='Name'].Value, 'app')].AutoScalingGroupName | [0]" \
    --output text)

URL="http://${ALB_DNS}/health/liveness"

echo "ALB:          ${ALB_DNS}"
echo "ASG:          ${ASG_NAME}"
echo "Health URL:   ${URL}"
echo

INSTANCE=$(aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names "${ASG_NAME}" \
  --query "AutoScalingGroups[0].Instances[0].InstanceId" \
  --output text)

echo "==> killing instance ${INSTANCE}"
aws ec2 terminate-instances --instance-ids "${INSTANCE}" >/dev/null

echo "==> polling ${URL} every 5s (timeout 10 min)"
DEADLINE=$(( $(date +%s) + 600 ))
DOWN_COUNT=0
while [ "$(date +%s)" -lt "${DEADLINE}" ]; do
  STATUS=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "${URL}" || echo "000")
  TS=$(date +%H:%M:%S)
  if [ "${STATUS}" = "200" ]; then
    if [ "${DOWN_COUNT}" -eq 0 ]; then
      printf "[%s] %s — still healthy\n" "${TS}" "${STATUS}"
    else
      printf "[%s] %s — recovered after %d failed checks\n" "${TS}" "${STATUS}" "${DOWN_COUNT}"
    fi
    DOWN_COUNT=0
  else
    DOWN_COUNT=$((DOWN_COUNT + 1))
    printf "[%s] %s — degraded (#%d)\n" "${TS}" "${STATUS}" "${DOWN_COUNT}"
  fi
  sleep 5
done

echo "==> ASG state at end of run:"
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names "${ASG_NAME}" \
  --query "AutoScalingGroups[0].Instances[].{Id:InstanceId, Health:HealthStatus, State:LifecycleState}" \
  --output table
