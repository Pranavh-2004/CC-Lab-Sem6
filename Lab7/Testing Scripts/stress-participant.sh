#!/usr/bin/env bash

cat << 'PEPE'
..................  ................................
.............-*#%%%%%#*+-...... -===-...............
...........*%%#+=-  -     ...*%@%##*+-..............
.........=##*=--+**#####**++- ..=**+++***+=.........
........*#***+*###*=- ... =+#*+ .. ++-  .... .......
.......*#*******= ..=#@@@@@@@@@@@*.. +%@@@@@@@@@#=..
.......#******=+%%@@@@@@@@%...=@@@@.@@@@@@@-..#@@@@.
......=#*****#-=@@@@@@@@@...=+.+@@@@#@@@@@...-. @@@=
.... +********#*- %@@@@@@...@@.*@@@@.@@@@@.. @.*@@@=
...+##**********+--=@@@@@@....*@@@@-.#@@@@@%*-@@@@@.
..*#************#*=-. *@@@@@@@@@@@...----+%@@@@@@+..
. %*************=+##*+- . -+#*=-..-%*-.-*+-.........
.+#******#******=   -==+=- .... +##**#*.. -- .......
.********-**++*##%#*+===--==+*###******%-.**####+...
.#****** ++ -----=+*##%%#####***********#******#% ..
.#********.#****++=----==+***###########*#***++=-+*.
.#*******+.+#-. -=+***++==---=================++++=.
.#*******#* =*=   -  -=++****+++++++++=-    =-......
.+#********#=-+*+- -=- .... ---      .+@%@@+. *+....
..+##*******#*=-+**= .-%%*-.. =+=====-.@@@@@@%.*#...
....*##*******#*=-=*#*++#@@@@* . -==-..@@@@@@@.=%...
......=###******#*+- -+++=--+**......*@@#*+--=## ...
........ +###******#*+- -=+++++*#**+==    -+*-......
........... +####*****#*+=----------=+**####*.......
...............-+*#######%%%%##**#%%%##*= ..........
...................  ------=-=====- ................
         kek ( ͡° ͜ʖ ͡°)

PEPE

set -euo pipefail

# -----------------------------------------------------------------------------
# Student Stress Script (macOS / Ubuntu / Linux)
# -----------------------------------------------------------------------------
# You only need this file.
#
# 1) Open terminal in the folder where this file exists.
# 2) Run:
#      chmod +x stress-participant.sh
#      ./stress-participant.sh
# 3) Enter:
#      - Username
#      - Password
#
# This script:
# - logs in once
# - sends repeated stress write requests in fixed ramp steps
# - prints only progress and final counts
# - does NOT create any log file
#
# Optional (for organizers/admin debugging only):
# - set DEVICE_ID_OVERRIDE to force a specific device id
#   Example: DEVICE_ID_OVERRIDE="device-lab-01" ./stress-participant.sh
# -----------------------------------------------------------------------------

STEP_PROFILE="180:10,180:5,180:2,180:1,180:0.5"
TEST_ID="class-stress"
BASE_URL="http://117.198.99.29:8787"

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

now_ms() {
  printf '%s' "$(( $(date +%s) * 1000 ))"
}

read -r -p "Username: " USERNAME
read -r -s -p "Password: " PASSWORD
echo ""

if [ -z "${USERNAME}" ] || [ -z "${PASSWORD}" ]; then
  echo "Username and Password are required." >&2
  exit 1
fi

DEVICE_ID="${DEVICE_ID_OVERRIDE:-student-${USERNAME}}"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

echo "Logging in..."
login_response="$tmp_dir/login.json"
set +e
login_status="$(
  curl -sS \
    -o "$login_response" \
    -w "%{http_code}" \
    -H "Content-Type: application/json" \
    -H "x-device-id: ${DEVICE_ID}" \
    -X POST "${BASE_URL}/api/auth/login" \
    -d "{\"username\":\"$(json_escape "$USERNAME")\",\"password\":\"$(json_escape "$PASSWORD")\"}"
)"
login_exit=$?
set -e

if [ "$login_exit" -ne 0 ]; then
  echo "Could not reach server. Check URL/network and try again." >&2
  exit 1
fi

if [ "$login_status" != "200" ]; then
  if [ "$login_status" = "403" ] && grep -q "SSO device mismatch" "$login_response"; then
    echo "Login blocked: this username is already bound to another device." >&2
    echo "Ask the organizer to reset device binding for username '${USERNAME}' via admin API." >&2
    echo "Then run this script again with the same username/password." >&2
    exit 1
  fi
  echo "Login failed (${login_status}): $(cat "$login_response")" >&2
  exit 1
fi

token="$(sed -n 's/.*"token":"\([^"]*\)".*/\1/p' "$login_response" | head -n 1)"
if [ -z "$token" ]; then
  echo "Login response did not contain a token." >&2
  exit 1
fi

echo "Login successful."
echo "Starting stress run. This will take about 15 minutes."
echo "Ramp profile: ${STEP_PROFILE}"

IFS=',' read -r -a steps <<<"$STEP_PROFILE"
request_index=0
total_ok=0
total_fail=0
step_number=0

for step in "${steps[@]}"; do
  step_number=$((step_number + 1))
  duration="${step%%:*}"
  interval="${step##*:}"

  if ! awk -v d="$duration" -v i="$interval" 'BEGIN { exit !(d > 0 && i >= 0) }'; then
    echo "Invalid internal STEP_PROFILE: ${step}" >&2
    exit 1
  fi

  step_label="step-${step_number}-every-${interval}s"
  step_deadline=$((SECONDS + duration))
  step_ok=0
  step_fail=0

  echo "Starting ${step_label}..."

  while [ "$SECONDS" -lt "$step_deadline" ]; do
    request_index=$((request_index + 1))
    current_ms="$(now_ms)"
    client_run_id="$(printf '%s' "${USERNAME}-${step_number}-${request_index}-${current_ms}" | cut -c1-120)"

    payload="$(printf '{"mode":"survival","clientRunId":"%s","events":[{"type":"READ","outcome":"COMPLETED","ts":%s},{"type":"WRITE","outcome":"COMPLETED","ts":%s},{"type":"SEARCH","outcome":"COMPLETED","ts":%s}],"metadata":{"testId":"%s","stepLabel":"%s","deviceIdHint":"%s"}}' \
      "$(json_escape "$client_run_id")" \
      "$current_ms" \
      "$((current_ms + 25))" \
      "$((current_ms + 50))" \
      "$TEST_ID" \
      "$step_label" \
      "$DEVICE_ID")"

    http_code="$(
      curl -sS \
        -o /dev/null \
        -w "%{http_code}" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer ${token}" \
        -X POST "${BASE_URL}/api/stress/transaction" \
        -d "$payload" || echo "000"
    )"

    if [ "$http_code" -ge 200 ] && [ "$http_code" -le 299 ]; then
      step_ok=$((step_ok + 1))
      total_ok=$((total_ok + 1))
    else
      step_fail=$((step_fail + 1))
      total_fail=$((total_fail + 1))
    fi

    if awk -v i="$interval" 'BEGIN { exit !(i > 0) }'; then
      sleep "$interval"
    fi
  done

  echo "Completed ${step_label}: ok=${step_ok}, failed=${step_fail}"
done

echo "Stress run complete."
echo "Total requests: $((total_ok + total_fail))"
echo "Success: ${total_ok}"
echo "Failed: ${total_fail}"
