#!/usr/bin/env bash
set -euo pipefail

WRANGLER="${WRANGLER:-npx wrangler}"
CONFIG="${CONFIG:-wrangler.jsonc}"

bash ./cf-build.sh
export PROJEKTOR_VERSION="$(cat vendor/VERSION)"

WRANGLER="$WRANGLER" bash ./scripts/migrate-then-deploy.sh "$CONFIG"

if ! $WRANGLER secret list --config "$CONFIG" 2>/dev/null | grep -q '"JWT_SECRET"'; then
	echo "==> Setting JWT_SECRET (generated once)"
	node -e "process.stdout.write(require('crypto').randomBytes(32).toString('hex'))" \
		| $WRANGLER secret put JWT_SECRET --config "$CONFIG"
fi

echo ""
echo "==> projektor is deployed."
echo "    Next: configure Cloudflare Access so you can log in — see CONFIGURE.md."
