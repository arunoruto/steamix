# The half that runs as root, from the two services in ./default.nix.
#
#   steamix-update check    does the flake describe a different system?
#   steamix-update install  build it and make it the system
#
# FLAKE and HOST name the system, OPERATION is `boot` or `switch`. Results go
# to files in the runtime directory, where ./steamos-update.sh reads them.

run=${RUNTIME_DIRECTORY:?}
state=${STATE_DIRECTORY:?}
profile=${STEAMIX_SYSTEM_PROFILE:-/nix/var/nix/profiles/system}
toplevel="$FLAKE#nixosConfigurations.\"$HOST\".config.system.build.toplevel"

nix() { command nix --extra-experimental-features "nix-command flakes" "$@"; }

# Written to a temporary name first, so a reader never sees half a file.
put() {
  printf '%s\n' "$2" > "$run/.$1"
  mv "$run/.$1" "$run/$1"
}

# What the flake points at right now. Costs one request, no evaluation.
fetch_id() {
  id=$(nix flake metadata --refresh --json "$FLAKE" | jq -r '.locked.narHash // empty')
  if [ -z "$id" ]; then
    echo "cannot tell which revision $FLAKE is at" >&2
    exit 1
  fi
}

check() {
  local seen_id="" seen_path=""
  rm -f "$run/available"
  fetch_id
  # Steam asks often, and evaluating a system takes a good while and a gigabyte
  # or two, possibly next to a running game. So evaluate each revision once.
  if [ -e "$state/evaluated" ]; then
    read -r seen_id seen_path < "$state/evaluated"
  fi
  if [ "$id" != "$seen_id" ]; then
    seen_path=$(nix eval --raw "$toplevel.outPath")
    echo "$id $seen_path" > "$state/evaluated"
  fi
  if [ "$seen_path" = "$(readlink -f "$profile")" ]; then
    put available 0
  else
    put available 1
  fi
}

# Nix's machine-readable log on stdin, a percentage in $run/progress. Downloads
# (activity type 103) and builds (104) report "done, expected, ..." as result
# type 105. The totals grow while Nix discovers more work, so never step back,
# and stop at 95: installing is still to come. Errors go on to the journal.
follow() {
  local last=0 kind rest
  jq --unbuffered -Rnr '
    foreach (inputs | ltrimstr("@nix ") | fromjson?) as $e ({on: {}, done: {}, want: {}};
      .error = null
      | if $e.action == "start" and ($e.type == 103 or $e.type == 104) then
          .on[$e.id | tostring] = true
        elif $e.action == "result" and $e.type == 105 and .on[$e.id | tostring] then
          .done[$e.id | tostring] = $e.fields[0] | .want[$e.id | tostring] = $e.fields[1]
        elif $e.action == "msg" and $e.level == 0 then
          .error = $e.msg
        else . end;
      if .error then "error " + (.error | gsub("\n"; " "))
      else
        ([.want[]] | add // 0) as $want
        | select($want > 0)
        | "percent \(([.done[]] | add) * 95 / $want | floor)"
      end)' \
    | while read -r kind rest; do
        if [ "$kind" = error ]; then
          printf '%s\n' "$rest" >&2
        elif [ "$rest" -gt "$last" ]; then
          put progress "$rest"
          last=$rest
        fi
      done
}

install() {
  local path
  rm -f "$run/result"
  # Gone again when this ends, however it ends: the next run's reader would
  # otherwise start by showing this one's last percentage.
  trap 'rm -f "$run/progress"' EXIT
  put progress 0
  fetch_id
  # The log goes down the pipe and the store path to a file, so a failed
  # build still fails this script (pipefail).
  # shellcheck disable=SC2069
  nix build --refresh --no-link --print-out-paths --log-format internal-json -v \
    "$toplevel" 2>&1 > "$run/.path" | follow
  path=$(cat "$run/.path")
  if [ ! -x "$path/bin/switch-to-configuration" ]; then
    echo "$toplevel did not build a NixOS system" >&2
    exit 1
  fi

  put progress 96
  nix-env --profile "$profile" --set "$path"
  "$path/bin/switch-to-configuration" "$OPERATION"

  echo "$id $path" > "$state/evaluated"
  put available 0
  put result "done"
}

case "${1:-}" in
  check) check ;;
  install) install ;;
  *)
    echo "usage: steamix-update check|install" >&2
    exit 64
    ;;
esac
