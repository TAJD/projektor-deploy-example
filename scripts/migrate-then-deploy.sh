#!/usr/bin/env bash
set -euo pipefail

WRANGLER="${WRANGLER:-npx wrangler}"
CONFIG="${1:?Usage: scripts/migrate-then-deploy.sh <wrangler config>}"

migrate() {
	echo "==> Applying D1 migrations (remote)"
	$WRANGLER d1 migrations apply DB --remote --config "$CONFIG"
}

if out="$($WRANGLER d1 migrations list DB --remote --config "$CONFIG" 2>&1)"; then
	migrate
	echo "==> Deploying Worker"
	$WRANGLER deploy --config "$CONFIG"
elif grep -qE "Couldn't find (a|an auto-provisioned) D1 DB named" <<<"$out"; then
	echo "==> First deploy: deploying Worker (creates the D1 database, KV namespace and R2 bucket by name)"
	$WRANGLER deploy --config "$CONFIG"
	migrate
else
	echo "$out" >&2
	echo "ERROR: could not read the D1 migration state, so nothing was deployed." >&2
	exit 1
fi
