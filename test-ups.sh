#!/bin/bash
# 2026-12-20 v1 — Exercise both UPS scripts with isolated fake executables.
# Run bash test-ups.sh from this directory. No real UPS, mail or power commands.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export TRACE="$d/events" NUT_MAIL_TO=ops@example.invalid
for name in qm shutdown upsc mail logger; do
    cat >"$d/$name" <<'MOCK'
#!/bin/bash
echo "${0##*/} $*" >>"$TRACE"
case ${0##*/} in
    qm) echo "$REPLY_JSON"; exit "$QM_STATUS" ;;
    upsc) echo 45 ;;
    mail) cat >/dev/null ;;
esac
MOCK
    chmod +x "$d/$name"
done
# Only these harmless utilities are reachable alongside our stubs.
for name in timeout python3 date cat; do ln -s "$(command -v "$name")" "$d/$name"; done
run() { PATH="$d" /bin/bash "$@"; }
run shutdown_script.sh
if run shutdown_script.sh --apply invalid; then exit 1; fi
[[ ! -f $TRACE ]]
for event in online onbatt lowbatt commbad replbatt nocomm; do run upssched-cmd.sh "$event"; done
[[ $(grep -c '^mail ' "$TRACE") == 6 ]]
! grep -q '^shutdown ' "$TRACE"
export QM_STATUS=0 REPLY_JSON='{"exited":1,"exitcode":0}'
run shutdown_script.sh --apply
grep -q 'hook completed' "$TRACE"
REPLY_JSON='{"exited":1,"exitcode":1}' run shutdown_script.sh --apply
QM_STATUS=124 run shutdown_script.sh --apply
[[ $(grep -c 'hook failed' "$TRACE") == 2 && $(grep -c '^shutdown -P now' "$TRACE") == 3 ]]
echo PASS
