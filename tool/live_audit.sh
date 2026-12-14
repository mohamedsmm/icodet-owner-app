#!/usr/bin/env bash
# Live audit: every endpoint the owner app reads, against the real server.
#
# Read-only. Nothing here creates, approves, edits or deletes anything.
#
# Usage (the token never has to leave the machine that runs this):
#   ICODET_TOKEN='...' ./tool/live_audit.sh
# or, to also check the login endpoint:
#   ICODET_EMAIL='owner@example.com' ICODET_PASSWORD='...' ./tool/live_audit.sh
#
# Optional:
#   ICODET_BASE=https://pos.icodet.net/api   (default)
#   ICODET_BRANCH=<branch id>                (a real branch to test the filters)
#
# Output: a markdown table on stdout and in ./live_audit_report.md

set -u

BASE="${ICODET_BASE:-https://pos.icodet.net/api/application-integration}"
BRANCH="${ICODET_BRANCH:-}"
REPORT="live_audit_report.md"
TOKEN="${ICODET_TOKEN:-}"

command -v curl >/dev/null || { echo "curl is required"; exit 2; }
command -v jq >/dev/null || { echo "jq is required"; exit 2; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
ROWS=""

# check <label> <method> <path> [jq-shape-expression] [body-json]
check() {
  local label="$1" method="$2" path="$3" shape="${4:-}" body="${5:-}"
  local out="$TMP/out.json" code
  local args=(-sS -o "$out" -w '%{http_code}' -X "$method" -H 'Accept: application/json')
  [ -n "$TOKEN" ] && args+=(-H "Authorization: Bearer $TOKEN")
  if [ -n "$body" ]; then
    args+=(-H 'Content-Type: application/json' --data "$body")
  fi

  code="$(curl "${args[@]}" "$BASE$path" 2>"$TMP/err")" || code="000"

  local verdict note
  if [ "$code" != "200" ]; then
    verdict="FAIL"
    note="HTTP $code"
    if [ -s "$TMP/err" ]; then note="$note · $(head -c 120 "$TMP/err")"; fi
  elif ! jq -e . "$out" >/dev/null 2>&1; then
    verdict="FAIL"
    note="رد مش JSON"
  elif [ -n "$shape" ] && ! jq -e "if type==\"object\" then (.data // .) else . end | $shape" "$out" >/dev/null 2>&1; then
    verdict="FAIL"
    note="الشكل مش متوقع: $(jq -c 'if type=="object" then (.data // .) | keys else (type + " len=" + (length|tostring)) end' "$out" 2>/dev/null | head -c 200)"
  else
    verdict="PASS"
    note="$(jq -c 'if type=="object" then (.data // .) | keys else (type + " len=" + (length|tostring)) end' "$out" 2>/dev/null | head -c 200)"
  fi

  if [ "$verdict" = "PASS" ]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); fi
  ROWS="$ROWS| $label | \`$method $path\` | $verdict | $note |"$'\n'
  printf '%-4s %-6s %-46s %s\n' "$verdict" "$method" "$path" "$note"
}

echo "== live audit against $BASE"

if [ -n "${ICODET_EMAIL:-}" ] && [ -n "${ICODET_PASSWORD:-}" ]; then
  login_body="$(jq -nc --arg e "$ICODET_EMAIL" --arg p "$ICODET_PASSWORD" \
    '{email:$e, password:$p, device_name:"live-audit"}')"
  check "تسجيل الدخول" POST "/auth/login" 'has("token")' "$login_body"
  minted="$(jq -r '(.data // .) | .token // empty' "$TMP/out.json" 2>/dev/null)"
  if [ -n "$minted" ]; then
    TOKEN="$minted"
    echo "-- using the token the login returned"
  fi
fi

if [ -z "$TOKEN" ]; then
  echo "لا يوجد توكن: شغّل السكربت بـ ICODET_TOKEN أو ICODET_EMAIL/ICODET_PASSWORD."
  exit 2
fi

# --- الملف الشخصي والجلسة -----------------------------------------------
check "المطعم (اسم/إعداد)"      GET "/pos/restaurant"                     'has("name")'
check "الفروع"                  GET "/pos/branches"                       'if type=="array" then length>=0 else has("branches") end'
if [ -z "$BRANCH" ]; then
  BRANCH="$(jq -r 'if type=="array" then .[0].id else ((.data // .) | if type=="array" then .[0].id else .branches[0].id end) end' "$TMP/out.json" 2>/dev/null)"
  [ "$BRANCH" = "null" ] && BRANCH=""
  echo "-- branch under test: ${BRANCH:-none found}"
fi

check "الإعدادات العامة"        GET "/platform/config"                    '.'
check "ضريبة"                   GET "/pos/tax-settings"                   '.'
check "إعدادات الفاتورة"        GET "/platform/receipt-settings"          '.'
check "أجهزة الحساب (قسم الأمان)" GET "/owner/devices"                     '.'

# --- الرئيسية ------------------------------------------------------------
check "الرئيسية (كل الفروع)"    GET "/owner/overview"                     'has("sales") and has("orders") and has("alerts")'
check "الرئيسية (فرع واحد)"     GET "/owner/overview?branch_id=${BRANCH:-1}" 'has("sales") and has("orders")'
check "التنبيهات"               GET "/pos/notifications"                  '.'

# --- الموافقات -----------------------------------------------------------
check "الموافقات"               GET "/owner/approval-requests"            '.'

# --- التقارير ------------------------------------------------------------
for period in today week month; do
  for section in sales items staff hours; do
    check "تقرير $section/$period" GET "/owner/reports/sales?period=$period&section=$section" '.'
  done
done
check "تقرير sales بفرع"        GET "/owner/reports/sales?period=week&section=sales&branch_id=${BRANCH:-1}" '.'
check "المكالمات (اليوم)"       GET "/owner/reports/calls?period=today"   '.'
check "المكالمات (أسبوع)"       GET "/owner/reports/calls?period=week"    '.'
check "المكالمات (شهر)"         GET "/owner/reports/calls?period=month"   '.'
check "المكالمات (مخصص)"        GET "/owner/reports/calls?period=custom&from=2026-12-01&to=2026-12-14" '.'

# --- المنيو والورديات والموظفين -----------------------------------------
check "المنيو"                  GET "/owner/menu/items"                   '.'
check "الورديات"                GET "/owner/shifts"                       '.'
check "الموظفين"                GET "/owner/staff"                        '.'
check "الأجهزة"                 GET "/owner/devices"                      '.'
check "الاشتراك/الترخيص"        GET "/owner/license"                      '.'

# --- إعدادات المالك ------------------------------------------------------
SETTINGS_Q=""
[ -n "$BRANCH" ] && SETTINGS_Q="?branch_id=$BRANCH"
for section in approvals cash notifications approvers; do
  check "إعدادات $section"      GET "/owner/settings/$section?branch_id=$BRANCH" '.'
done

{
  echo "# Live audit — $BASE"
  echo
  echo "التاريخ: $(date -u '+%Y-%m-%d %H:%M UTC')"
  echo
  echo "| العنصر | النداء | النتيجة | ملاحظة |"
  echo "| --- | --- | --- | --- |"
  printf '%s' "$ROWS"
  echo
  echo "PASS: $PASS · FAIL: $FAIL"
} > "$REPORT"

echo
echo "PASS: $PASS · FAIL: $FAIL — التقرير في $REPORT"
[ "$FAIL" -eq 0 ]
