#!/usr/bin/env bash
# Shared on-disk format for the local installer's pre-install Homebrew states.

# Return whether stored Homebrew state is valid.
is_valid_homebrew_state() {
  case "$1" in
  started | stopped | not-installed) return 0 ;;
  *) return 1 ;;
  esac
}

# Load saved Homebrew service state.
load_homebrew_state() {
  local key
  local value

  while IFS='=' read -r key value || [ -n "$key" ]; do
    case "$key" in
    calendar) brew_calendar_previous_state="$value" ;;
    network) brew_network_previous_state="$value" ;;
    esac
  done <"$service_state_file"

  if ! is_valid_homebrew_state "$brew_calendar_previous_state"; then
    echo "Invalid calendar-agent state in $service_state_file" >&2
    exit 1
  fi
  if ! is_valid_homebrew_state "$brew_network_previous_state"; then
    echo "Invalid network-agent state in $service_state_file" >&2
    exit 1
  fi
}

# Persist Homebrew service state.
write_homebrew_state() {
  local stage="${service_state_file}.local-install.$$"

  if ! cat >"$stage" <<EOF_STATE
calendar=$brew_calendar_previous_state
network=$brew_network_previous_state
EOF_STATE
  then
    rm -f "$stage"
    return 1
  fi

  if ! chmod 0600 "$stage" || ! mv -f "$stage" "$service_state_file"; then
    rm -f "$stage"
    return 1
  fi
}
