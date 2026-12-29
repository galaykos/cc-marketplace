#!/usr/bin/env bash
# CB-1: a pinned action stays silent with a version comment or quotes; a tag with a comment still warns.
. "$(dirname "$0")/setup.sh"

mkdir -p "$T/cb-wf/.github/workflows"
sha=0123456789abcdef0123456789abcdef01234567
printf 'on: push\npermissions:\n  contents: read\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: acme/one@%s # v2.31.1\n      - uses: "acme/two@%s"\n      - uses: acme/three@v2 # v2.0.0\n' "$sha" "$sha" > "$T/cb-wf/.github/workflows/ci.yml"
out=$(bash "$code/parts/devops/scripts/workflow-audit.sh" --dir "$T/cb-wf/.github/workflows")
case "$out" in *acme/one*|*acme/two*) bad "workflow-audit: a SHA pin with a comment or quotes is not flagged" "$out" ;; *) ok ;; esac
case "$out" in *"commit SHA: acme/three@v2"$'\n'*) ok ;; *) bad "workflow-audit: a tag with a comment is still flagged" "$out" ;; esac

# CB-2: stages, flags and scratch are not images; compose pins are checked unless the service builds the image.
mkdir -p "$T/cb-scan"
printf 'FROM php:8.5-fpm AS base\nFROM base AS dev\nFROM --platform=$BUILDPLATFORM node:latest AS assets\nFROM scratch\n' > "$T/cb-scan/Dockerfile"
printf 'services:\n  app:\n    build: .\n    image: my-app\n  db:\n    image: mysql\n  cache:\n    image: "redis:8.12" # pinned\n  api:\n    image: ${API_IMAGE}\n' > "$T/cb-scan/compose.yaml"
out=$(bash "$code/parts/stack-scan/scripts/scan.sh" "$T/cb-scan")
case "$out" in *"image 'base'"*|*"image '--platform"*|*"image 'scratch'"*) bad "scan: a stage, a FROM flag or scratch is not an unpinned image" "$out" ;; *) ok ;; esac
case "$out" in *"Dockerfile uses unpinned image 'node:latest'"*) ok ;; *) bad "scan: the image after --platform is read" "$out" ;; esac
case "$out" in *"compose.yaml uses unpinned image 'mysql'"*) ok ;; *) bad "scan: an unpinned compose image is flagged" "$out" ;; esac
case "$out" in *"image 'my-app'"*|*"image '\${API_IMAGE"*|*"image 'redis"*|*"# pinned"*) bad "scan: a built or pinned compose image is not flagged" "$out" ;; *) ok ;; esac

# CB-30: every added type is a finding when deleted; a stateless one beside it is not.
types="aws_kms_key aws_redshift_cluster aws_opensearch_domain aws_docdb_cluster aws_neptune_cluster aws_elasticache_replication_group google_bigquery_dataset google_bigquery_table google_spanner_database azurerm_cosmosdb_account azurerm_key_vault"
printf '%s\n' $types aws_instance | jq -Rn '{format_version: "1.2", resource_changes: [inputs | {address: (. + ".x"), type: ., change: {actions: ["delete"]}}]}' > "$T/cb-plan.json"
out=$(bash "$code/parts/devops/scripts/plan-audit.sh" "$T/cb-plan.json"); rc=$?
if [ "$rc" = 2 ] && [ "$(printf '%s\n' "$out" | grep -c '^stateful ')" = 11 ]; then ok; else bad "plan-audit: the 11 added types are stateful, aws_instance is not" "rc=$rc $out"; fi

finish
