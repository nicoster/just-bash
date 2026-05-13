# Built-in initialization script for just-bash-nx CLI.
# This file is sourced implicitly unless --no-init is provided.

export JUST_BASH=1

# Reusable host-command mocks for npx just-bash-nx verification.
# Source this file inside the same shell process as the script under test.

# ---------- helpers ----------
_mock_now_ms() {
  date +%s000
}

_mock_escape_json() {
  # Minimal JSON string escaper for test data.
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# Parse repeatable flags as lines into stdout.
# usage: _mock_collect_flag_values "--jid" "$@"
_mock_collect_flag_values() {
  flag="$1"
  shift
  while [ "$#" -gt 0 ]; do
    if [ "$1" = "$flag" ] && [ "$#" -ge 2 ]; then
      printf '%s\n' "$2"
      shift 2
      continue
    fi
    shift
  done
}

_mock_find_next() {
  flag="$1"
  shift
  while [ "$#" -gt 0 ]; do
    if [ "$1" = "$flag" ] && [ "$#" -ge 2 ]; then
      printf '%s' "$2"
      return 0
    fi
    shift
  done
  return 1
}

# ---------- command mocks ----------

fetch-messages() {
  thread_ts="$(_mock_find_next --thread-timestamp "$@" || true)"
  days="$(_mock_find_next --days "$@" || true)"
  [ -z "$days" ] && days=2

  ts="$(_mock_now_ms)"
  msg_text="mock message"
  if [ -n "$thread_ts" ]; then
    msg_text="mock message for thread ${thread_ts}"
    ts="$thread_ts"
  fi

  cat <<JSON
{"messages":[{"messageId":"m-1","content":"$(_mock_escape_json "$msg_text")","time":$ts,"senderJid":"mock.user@xmpp.zoom.us"}],"participants":[{"jid":"mock.user@xmpp.zoom.us","displayName":"Mock User"}],"currentUser":{"jid":"me@xmpp.zoom.us","displayName":"Me"},"meta":{"days":$days,"threadTimestamp":"$(_mock_escape_json "${thread_ts:-}")"}}
JSON
}

get-user() {
  jid="$(_mock_find_next --jid "$@" || true)"
  query="$(_mock_find_next --query "$@" || true)"
  email="$(_mock_find_next --email "$@" || true)"

  if [ -n "$jid" ]; then
    cat <<JSON
{"matchType":"exact","query":"$(_mock_escape_json "$jid")","user":{"jid":"$(_mock_escape_json "$jid")","displayName":"Mock By JID","email":"mock@zoom.us"}}
JSON
    return 0
  fi

  if [ -n "$query" ]; then
    cat <<JSON
{"matchType":"exact","query":"$(_mock_escape_json "$query")","user":{"jid":"mock.query@xmpp.zoom.us","displayName":"$(_mock_escape_json "$query")"}}
JSON
    return 0
  fi

  if [ -n "$email" ]; then
    cat <<JSON
{"matchType":"exact","query":"$(_mock_escape_json "$email")","user":{"jid":"mock.email@xmpp.zoom.us","displayName":"Mock By Email","email":"$(_mock_escape_json "$email")"}}
JSON
    return 0
  fi

  echo '{"matchType":"not_found","query":"","candidates":[]}'
}

send-chat() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  content="$(_mock_find_next --content "$@" || true)"
  thread_ts="$(_mock_find_next --thread-timestamp "$@" || true)"
  [ -z "$sid" ] && sid="mock-session"

  cat <<JSON
{"messageId":"msg-$(_mock_now_ms)","sessionId":"$(_mock_escape_json "$sid")","echo":{"content":"$(_mock_escape_json "${content:-}")","threadTimestamp":"$(_mock_escape_json "${thread_ts:-}")"}}
JSON
}

edit-chat() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  mid="$(_mock_find_next --message-id "$@" || true)"
  content="$(_mock_find_next --content "$@" || true)"
  [ -z "$sid" ] && sid="mock-session"
  [ -z "$mid" ] && mid="mock-message-id"

  cat <<JSON
{"ok":true,"sessionId":"$(_mock_escape_json "$sid")","messageId":"$(_mock_escape_json "$mid")","updatedContent":"$(_mock_escape_json "${content:-}")"}
JSON
}

add-members() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  [ -z "$sid" ] && sid="mock-session"

  jids="$(_mock_collect_flag_values --jid "$@")"
  emails="$(_mock_collect_flag_values --email "$@")"

  invited=0
  [ -n "$jids" ] && invited=$((invited + $(printf '%s\n' "$jids" | sed '/^$/d' | wc -l | tr -d ' ')))
  [ -n "$emails" ] && invited=$((invited + $(printf '%s\n' "$emails" | sed '/^$/d' | wc -l | tr -d ' ')))

  first_jid=""
  if [ -n "$jids" ]; then
    first_jid="$(printf '%s\n' "$jids" | sed -n '1p')"
  fi

  if [ -n "$first_jid" ] && [ "${MOCK_ADD_MEMBERS_DENY_FIRST:-0}" = "1" ]; then
    cat <<JSON
{"sessionId":"$(_mock_escape_json "$sid")","invitedCount":$((invited-1)),"notAllowedList":[{"jid":"$(_mock_escape_json "$first_jid")","reason":"mock_denied"}],"echo":{"jids":"$(_mock_escape_json "$jids")","emails":"$(_mock_escape_json "$emails")"}}
JSON
    return 0
  fi

  cat <<JSON
{"sessionId":"$(_mock_escape_json "$sid")","invitedCount":$invited,"notAllowedList":[],"echo":{"jids":"$(_mock_escape_json "$jids")","emails":"$(_mock_escape_json "$emails")"}}
JSON
}

add-mention-group() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  name="$(_mock_find_next --name "$@" || true)"
  desc="$(_mock_find_next --description "$@" || true)"
  members="$(_mock_collect_flag_values --member "$@")"
  [ -z "$sid" ] && sid="mock-session"
  [ -z "$name" ] && name="@mock"
  member_count=0
  [ -n "$members" ] && member_count="$(printf '%s\n' "$members" | sed '/^$/d' | wc -l | tr -d ' ')"

  cat <<JSON
{"ok":true,"channelId":"$(_mock_escape_json "$sid")","name":"$(_mock_escape_json "$name")","description":"$(_mock_escape_json "${desc:-}")","memberCount":$member_count}
JSON
}

get-members() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  [ -z "$sid" ] && sid="mock-session"
  force="false"
  if _mock_find_next --force-update "$@" >/dev/null 2>&1; then
    force="true"
  fi

  cat <<JSON
{"sessionId":"$(_mock_escape_json "$sid")","memberCount":2,"members":[{"jid":"a@xmpp.zoom.us"},{"jid":"b@xmpp.zoom.us"}],"pendingMembers":[],"meta":{"forceUpdate":$force}}
JSON
}

create-channel() {
  name="$(_mock_find_next --name "$@" || true)"
  [ -z "$name" ] && name="~mock"
  public=false
  if _mock_find_next --public "$@" >/dev/null 2>&1; then
    public=true
  fi
  jids="$(_mock_collect_flag_values --jid "$@")"

  cat <<JSON
{"id":"$(_mock_escape_json "${name}@conference.xmpp.zoom.us")","jid":"$(_mock_escape_json "${name}@conference.xmpp.zoom.us")","channelId":"$(_mock_escape_json "sid-${name}")","subject":"$(_mock_escape_json "$name")","meta":{"isPublic":$public,"jids":"$(_mock_escape_json "$jids")"}}
JSON
}

get-channel() {
  name="$(_mock_find_next --name "$@" || true)"
  [ -z "$name" ] && name="~mock"
  if [ "$name" = "~missing" ]; then
    echo '{"found":false,"subject":"~missing","reason":"not_found","message":"Channel \"~missing\" was not found."}'
    return 0
  fi

  cat <<JSON
{"id":"$(_mock_escape_json "${name}@conference.xmpp.zoom.us")","jid":"$(_mock_escape_json "${name}@conference.xmpp.zoom.us")","channelId":"$(_mock_escape_json "sid-${name}")","subject":"$(_mock_escape_json "$name")","deeplink":"zoommtg://chat?sid=$(_mock_escape_json "sid-${name}")"}
JSON
}

open-session() {
  sid="$(_mock_find_next --session-id "$@" || true)"
  [ -z "$sid" ] && sid="mock-session"

  cat <<JSON
{"ok":true,"sessionId":"$(_mock_escape_json "$sid")","deeplink":"zoommtg://chat?sid=$(_mock_escape_json "$sid")"}
JSON
}

create-or-update-skill() {
  content="$(_mock_find_next --content "$@" || true)"
  update_sid="$(_mock_find_next --update-session-id "$@" || true)"
  update_mid="$(_mock_find_next --update-message-id "$@" || true)"
  cmds="$(_mock_collect_flag_values --command "$@")"
  refs="$(_mock_collect_flag_values --reference "$@")"

  mode="create"
  if [ -n "$update_sid" ] || [ -n "$update_mid" ]; then
    mode="update"
  fi

  cat <<JSON
{"channelId":"${update_sid:-mock-session}","messageId":"skill-$(_mock_now_ms)","mode":"$mode","echo":{"content":"$(_mock_escape_json "${content:-}")","commands":"$(_mock_escape_json "$cmds")","references":"$(_mock_escape_json "$refs")","updateSessionId":"$(_mock_escape_json "${update_sid:-}")","updateMessageId":"$(_mock_escape_json "${update_mid:-}")"}}
JSON
}
