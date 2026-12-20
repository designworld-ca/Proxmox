#!/bin/bash
# 2026-12-20 v2.0 — Fix date assignment, validate guest result and bound UPS shutdown.
# Proxmox VE, Bash, GNU timeout, Python 3, qm, logger, shutdown. Optional mail.
# Preview: ./shutdown_script.sh --dry-run
# NUT only: /etc/nut/shutdown_script.sh --apply 100 /usr/local/sbin/safe_shutdown.sh
# The guest hook must already exist. Host poweroff proceeds even if the hook fails.
set -u
mode=${1:---dry-run}
vm=${2:-100}
hook=${3:-/usr/local/sbin/safe_shutdown.sh}
if (( $# > 3 )) || [[ $mode != --apply && $mode != --dry-run ]] ||
   [[ ! $vm =~ ^[1-9][0-9]{2,8}$ || ! $hook =~ ^/[a-zA-Z0-9_./-]+$ || $hook == *..* ]]; then
    echo "Usage: $0 [--dry-run|--apply] [VMID] [absolute-guest-hook]" >&2
    exit 2
fi
if [[ $mode == --dry-run ]]; then
    printf 'Preview: guest %s hook %s (60s limit), then host poweroff\n' "$vm" "$hook"
    exit 0
fi
# Never turn a guest-agent or mail failure into an indefinite delay on battery.
log() { timeout -k 1s 2s logger -t nut-shutdown -- "$1" || echo "$1" >&2; }
now=$(date -Is)
log "UPS shutdown requested at $now"
if [[ -n ${NUT_MAIL_TO:-} && $NUT_MAIL_TO != -* ]]; then
    printf 'UPS shutdown at %s\n' "$now" | timeout -k 1s 4s mail -s "UPS shutdown" "$NUT_MAIL_TO" || log "Mail failed"
fi
if result=$(timeout -k 2s 60s qm guest exec "$vm" --timeout 55 -- /bin/bash "$hook") &&
   python3 -c 'import json,sys; r=json.load(sys.stdin); sys.exit(0 if r.get("exited")==1 and r.get("exitcode")==0 else 1)' <<<"$result"; then
    log "Guest hook completed"
else
    log "Guest hook failed, timed out or returned an invalid result. Continuing host shutdown."
fi
exec shutdown -P now
