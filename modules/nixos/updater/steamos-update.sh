# The command behind Gaming Mode's update page. Steam runs it as the session
# user, inside its own sandbox:
#
#   steamos-update --supports-duplicate-detection   non-zero means no
#   steamos-update check                            is there an update?
#   steamos-update                                  install it
#
# The exit codes are Valve's: 0 an update is available or was installed, 1 an
# error, 7 nothing to do, 8 installed earlier and waiting for a restart.

# Steam's runtime libraries must not leak into the system's tools.
unset LD_LIBRARY_PATH LD_PRELOAD

run=${STEAMIX_UPDATER_RUN:-/run/steamix-updater}
booted=${STEAMIX_BOOTED_SYSTEM:-/run/booted-system}
current=${STEAMIX_CURRENT_SYSTEM:-/run/current-system}
profile=${STEAMIX_SYSTEM_PROFILE:-/nix/var/nix/profiles/system}

same() { [ "$1" -ef "$2" ]; }

# Installed but not running: the whole system waits for the next boot, or it
# was switched to live and only its kernel is waiting.
restart_needed() {
  ! same "$current" "$profile" || ! same "$booted/kernel" "$profile/kernel"
}

check() {
  if restart_needed; then
    exit 8
  fi
  if [ "$UPDATER_ENABLED" != 1 ]; then
    exit 7
  fi
  systemctl start steamix-update-check.service || exit 1
  case "$(cat "$run/available" 2> /dev/null)" in
    1) exit 0 ;;
    0) exit 7 ;;
    *) exit 1 ;;
  esac
}

install() {
  local job status shown="" percent
  if [ "$UPDATER_ENABLED" != 1 ]; then
    exit 7
  fi

  # The service does the work, so leaving the update page does not interrupt
  # it. `systemctl start` returns when it has finished; until then, pass its
  # progress on.
  systemctl start steamix-update.service &
  job=$!
  while kill -0 "$job" 2> /dev/null; do
    percent=$(cat "$run/progress" 2> /dev/null || true)
    if [ -n "$percent" ] && [ "$percent" != "$shown" ]; then
      echo "$percent%"
      shown=$percent
    fi
    sleep 1
  done
  status=0
  wait "$job" || status=$?
  if [ "$status" != 0 ] || [ "$(cat "$run/result" 2> /dev/null)" != "done" ]; then
    exit 1
  fi
  echo "100%"
}

case "${1:-}" in
  check) check ;;
  "") install ;;
  # Capability probes, for features this does not have.
  *) exit 1 ;;
esac
