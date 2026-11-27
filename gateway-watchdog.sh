#!/bin/bash
# Hermes gateway watchdog — launchd her 5 dakikada çalıştırır.
# Gateway servisi kurulu ama çalışmıyorsa yeniden başlatır. Servis henüz kurulu değilse hiçbir şey yapmaz.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
LABEL="ai.hermes.gateway"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/.hermes/logs/gateway-watchdog.log"
# gateway gui/ yerine user/ domain'inde olabiliyor; hangisindeyse onu kullan
DOM="gui/$(id -u)"; launchctl print "user/$(id -u)/$LABEL" >/dev/null 2>&1 && DOM="user/$(id -u)"
mkdir -p "$(dirname "$LOG")"
[ -f "$PLIST" ] || exit 0

state=$(launchctl print "$DOM/$LABEL" 2>/dev/null | awk -F'= ' '/^\tstate =/{print $2; exit}')
[ "$state" = "running" ] && exit 0

echo "$(date '+%F %T') gateway state='${state:-yüklü değil}' → yeniden başlatılıyor" >> "$LOG"
if [ -z "$state" ]; then
  launchctl bootstrap "$DOM" "$PLIST" >> "$LOG" 2>&1
fi
launchctl kickstart -k "$DOM/$LABEL" >> "$LOG" 2>&1
sleep 5
echo "$(date '+%F %T') sonrası: $(launchctl print "$DOM/$LABEL" 2>/dev/null | awk -F'= ' '/^\tstate =/{print $2; exit}')" >> "$LOG"
