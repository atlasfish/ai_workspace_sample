#!/usr/bin/env bash
action=$1
workspace=$2
target=$3
jobs=$4
state=$5
pid_file=$state/build.pid
exit_file=$state/build.exit
log_file=$state/build.log

running() {
    test -f "$pid_file" && kill -0 "$(cat "$pid_file")" 2>/dev/null
}

status() {
    if test -f "$exit_file"; then
        code=$(cat "$exit_file")
        if test "$code" = 0; then echo state=succeeded; else echo state=failed; fi
        echo "exit_code=$code"
    elif running; then
        echo state=running
        echo "pid=$(cat "$pid_file")"
    elif test -f "$pid_file"; then
        echo state=interrupted
    else
        echo state=idle
    fi
    echo "log=$log_file"
}

case "$action" in
    status) status ;;
    log) if test -f "$log_file"; then tail -n 60 "$log_file"; else status; fi ;;
    start)
        if running; then status; exit 0; fi
        mkdir -p -- "$state" || exit $?
        rm -f -- "$exit_file"
        nohup bash "$0" run "$workspace" "$target" "$jobs" "$state" >"$log_file" 2>&1 </dev/null &
        echo $! >"$pid_file"
        echo state=started
        echo "pid=$(cat "$pid_file")"
        echo "log=$log_file"
        ;;
    run)
        (
            set -eo pipefail
            cd "$workspace"
            export TERM=dumb
            source build/envsetup.sh
            lunch "$target"
            m "-j$jobs"
        )
        code=$?
        echo "$code" >"$exit_file"
        echo "Build finished: exit_code=$code"
        exit "$code"
        ;;
    *) echo "Unknown action: $action" >&2; exit 2 ;;
esac
