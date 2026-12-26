#!/usr/bin/env bash
# OPTIONAL clean-up after the final evaluation: empties (all versions) and deletes the state bucket.
# Run this only when you are completely finished: afterwards the Terraform state is gone.
set -euo pipefail

ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="techfest-tfstate-${ACCOUNT}"

read -r -p "Delete bucket $BUCKET and ALL its versions? Type the bucket name to confirm: " ANSWER
[ "$ANSWER" = "$BUCKET" ] || { echo "Cancelled."; exit 1; }

while true; do
  BATCH="$(aws s3api list-object-versions --bucket "$BUCKET" --max-items 500 --output json \
    | jq -c '{Objects: ([.Versions[]?, .DeleteMarkers[]?] | map({Key: .Key, VersionId: .VersionId})), Quiet: true}')"
  COUNT="$(jq '.Objects | length' <<<"$BATCH")"
  [ "$COUNT" -gt 0 ] || break
  aws s3api delete-objects --bucket "$BUCKET" --delete "$BATCH" >/dev/null
done

aws s3api delete-bucket --bucket "$BUCKET"
echo "Deleted $BUCKET."
