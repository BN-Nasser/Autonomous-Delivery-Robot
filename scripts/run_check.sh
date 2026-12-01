#!/usr/bin/env bash
# Checks a RUNNING stack (./app and ./chat already started by the caller).
#   scripts/run_check.sh APP_LOG CHAT_LOG [WAIT_SECONDS]
# Asserts: dashboard answers, the expected ROS nodes and action servers are up, the
# model nodes report their models, topics exist, and the logs hold no errors.
# Exit code 0 = everything held. Prints what it saw either way.
set +u
APP_LOG="${1:?app log}"; CHAT_LOG="${2:?chat log}"; WAIT="${3:-900}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
# shellcheck disable=SC1091
source "$ROOT/scripts/env.sh"
# shellcheck disable=SC1091
source "$ROOT/install/setup.bash"
export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
bad=0
START=$(date +%s)
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; bad=1; }

wait_for() {  # wait_for "description" command...
  local what="$1"; shift
  while :; do
    local t=$(( $(date +%s) - START ))
    if "$@" >/dev/null 2>&1; then pass "$what (after ${t}s)"; return 0; fi
    [ "$t" -ge "$WAIT" ] && break
    sleep 5
  done
  fail "$what (not seen within ${WAIT}s)"; return 1
}
has_node()   { ros2 node list 2>/dev/null | grep -qE "$1"; }
has_action() { ros2 action list 2>/dev/null | grep -qE "$1"; }
has_topic()  { ros2 topic list 2>/dev/null | grep -qE "$1"; }
logs_have()  { cat "$APP_LOG" "$CHAT_LOG" 2>/dev/null | grep -qiE "$1"; }

wait_for "dashboard answers on 8502" curl -fsS http://127.0.0.1:8502/_stcore/health
wait_for "rosbridge listens on 9090" bash -c "(ss -ltn || netstat -ltn) 2>/dev/null | grep -q ':9090 '"
for n in rosbridge_websocket web_video_server app_goal_gateway order_logger_node yasmin_viewer; do
  wait_for "node /$n is up" has_node "/${n}\$"
done
wait_for "a llama node is up"   has_node "llama"
wait_for "a whisper node is up" has_node "whisper"
wait_for "a piper node is up"   has_node "piper"
wait_for "llama action server is up" has_action "llama"

echo "---- ros2 node list";   ros2 node list 2>&1
echo "---- ros2 action list"; ros2 action list 2>&1
echo "---- ros2 topic list";  ros2 topic list 2>&1
has_topic "^/rosout\$" && pass "/rosout exists" || fail "/rosout missing"
has_topic "llama|whisper|piper|chat" && pass "chatbot topics exist" || fail "no chatbot topics"

# Models: these nodes load their model while configuring, so "active" means the model is loaded.
is_active() { ros2 lifecycle get "$1" 2>/dev/null | grep -qi '^active'; }
wait_for "llama node is active (Qwen model loaded)"      is_active /llama/llama_node
wait_for "whisper node is active (Whisper model loaded)" is_active /whisper/whisper_node
wait_for "piper node is active (voice model loaded)"     is_active /piper_node
wait_for "llama logged Activated"                        logs_have '\[llama_node\] Activated'
wait_for "chatbot state machine reached LISTENING"       logs_have "GREETING.*succeeded.*LISTENING"

# Errors in the logs. Known-harmless lines can be added to the allow list below.
# No sound card, microphone or camera on a CI machine: those lines are expected there.
ALLOW='ALSA|paplay|Audio init failed|Couldn.t open audio device'
errs=$(cat "$APP_LOG" "$CHAT_LOG" 2>/dev/null | grep -iE 'traceback|\[ERROR\]|fatal|segmentation|process has died|exception' | grep -vE "$ALLOW" | head -40)
if [ -n "$errs" ]; then echo "$errs"; fail "errors found in logs"; else pass "no errors in the app/chat logs"; fi
exit $bad
