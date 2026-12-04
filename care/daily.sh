#!/bin/bash
# Office AI Box care plan, run every morning by launchd: health check daily, safe update on Sundays,
# backup restore test and the monthly report on the 1st.
set -u
BOX_HOME="${BOX_HOME:-$HOME/OfficeAI}"; export BOX_HOME
CARE="$BOX_HOME/care"
cd "$CARE" || exit 1
echo "== $(date '+%F %T')"
/usr/bin/python3 "$CARE/health.py"
[ "$(date +%u)" = "7" ] && /bin/bash "$CARE/update.sh"
if [ "$(date +%d)" = "01" ]; then /bin/bash "$CARE/restore_test.sh"; /usr/bin/python3 "$CARE/report.py"; fi
