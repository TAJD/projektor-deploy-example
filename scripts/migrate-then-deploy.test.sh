#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

cat >"$TMP/wrangler" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$LOG"
if [ "$1 $2 $3" = "d1 migrations list" ]; then
	case "$MODE" in
		upgrade) echo "No migrations to apply"; exit 0 ;;
		first) echo "Couldn't find a D1 DB named 'projektor' (bound as 'DB') in the API." >&2; exit 1 ;;
		first-auto) echo "Couldn't find an auto-provisioned D1 DB named 'projektor-db' in the API." >&2; exit 1 ;;
		no-binding) echo "Couldn't find a D1 DB with the name or binding 'DB' in your wrangler.toml file." >&2; exit 1 ;;
		auth) echo "Authentication error [code: 10000]" >&2; exit 1 ;;
	esac
fi
EOF
chmod +x "$TMP/wrangler"

run() {
	local mode="$1" expected="$2" status=0
	: >"$TMP/log"
	LOG="$TMP/log" MODE="$mode" WRANGLER="$TMP/wrangler" bash "$HERE/migrate-then-deploy.sh" cfg.toml >/dev/null 2>&1 || status=$?
	local got
	got="$(grep -v "migrations list" "$TMP/log" | cut -d' ' -f1-3 | paste -sd'|' - || true)"
	[ "$status" != 0 ] && got="${got}|exit"
	if [ "$got" = "$expected" ]; then
		echo "ok   $mode: $got"
	else
		echo "FAIL $mode: expected '$expected', got '$got'"
		fails=1
	fi
}

run upgrade "d1 migrations apply|deploy --config cfg.toml"
run first "deploy --config cfg.toml|d1 migrations apply"
run first-auto "deploy --config cfg.toml|d1 migrations apply"
run no-binding "|exit"
run auth "|exit"

exit "$fails"
