#!/bin/bash
# 2026-12-20 v2.0 — Handle all six NUT events, initialize every message, omit process dumps.
# Requires Bash, GNU timeout, logger and upsc. Set NUT_MAIL_TO for optional mail.
# Example: ./upssched-cmd.sh --dry-run commbad. NUT calls the event directly.
# Notification only. upsmon owns shutdown decisions.
set -u
preview=false
if [[ ${1:-} == --dry-run ]]; then preview=true; shift; fi
[[ $# == 1 ]] || exit 2
ups=${UPSNAME:-BACKUPSPRO@localhost}
case "$1" in
    online) msg='Line power restored' ;;
    onbatt) msg='On battery' ;;
    lowbatt) msg='Battery low' ;;
    commbad) msg='Communication lost' ;;
    replbatt) msg='Replace battery' ;;
    nocomm) msg='UPS unavailable' ;;
    *) echo 'Unknown NUT event' >&2; exit 2 ;;
esac
if $preview; then printf '%s: %s\n' "$ups" "$msg"; exit 0; fi
charge=$(timeout -k 1s 3s upsc "$ups" battery.charge 2>/dev/null) || charge=unknown
body="$ups: $msg (charge: $charge)"
logger -t upssched-cmd -- "$body" || echo "$body" >&2
if [[ -n ${NUT_MAIL_TO:-} && $NUT_MAIL_TO != -* ]]; then
    printf '%s\n' "$body" | timeout -k 1s 5s mail -s "UPS: $msg" "$NUT_MAIL_TO"
fi
