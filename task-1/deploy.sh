#!/usr/bin/env bash
# UNTESTED. Deploys one image; rolls back if unhealthy.
set -euo pipefail
IMAGE="$1"

# Known good version, saved before the release
PREV=$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].taskDefinition' --output text)

aws ecs describe-task-definition --task-definition "$PREV" \
  --query taskDefinition \
| jq --arg img "$IMAGE" '.containerDefinitions[0].image=$img
  | del(.taskDefinitionArn,.revision,.status,.requiresAttributes,
        .compatibilities,.registeredAt,.registeredBy)' > td.json

NEW=$(aws ecs register-task-definition --cli-input-json file://td.json \
  --query 'taskDefinition.taskDefinitionArn' --output text)

aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$NEW"

if ! { aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE" \
       && curl -fsS --retry 5 --retry-all-errors "$APP_URL/health"; }; then
  echo "Health check failed, rolling back to $PREV"
  aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$PREV"
  aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE"
  exit 1
fi
