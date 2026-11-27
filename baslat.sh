#!/bin/bash
# Mini taşındıktan/elektrik gidip geldikten sonra her şeyi ayağa kaldırır + kontrol eder.
# Normalde açılışta zaten otomatik başlar (autorestart + autologin + launchd); bu komut garanti/kontrol içindir.
# Air'den: ssh mini bash ~/hermes-server/baslat.sh
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
DOM="gui/$(id -u)"; sorun=0
ok(){ echo "  ✓ $*"; }; bad(){ echo "  ✗ $*"; sorun=$((sorun+1)); }

dom(){ launchctl print "user/$(id -u)/$1" >/dev/null 2>&1 && echo "user/$(id -u)" || echo "$DOM"; }  # gateway user/ domain'inde olabilir
for L in sh.brew.colima ai.hermes.gateway com.egehan.hermes-watchdog; do
  D=$(dom $L)
  launchctl print "$D/$L" >/dev/null 2>&1 || launchctl bootstrap "$D" "$HOME/Library/LaunchAgents/$L.plist" 2>/dev/null
  launchctl kickstart "$D/$L" 2>/dev/null   # -k yok: çalışanı öldürmez
done

for _ in $(seq 1 40); do docker info >/dev/null 2>&1 && break; sleep 3; done
docker info >/dev/null 2>&1 && ok "docker (colima) ayakta" || bad "docker ayağa kalkmadı (colima start)"

st=""; for _ in $(seq 1 10); do
  st=$(launchctl print "$(dom ai.hermes.gateway)/ai.hermes.gateway" 2>/dev/null | awk -F'= ' '/^\tstate =/{print $2; exit}')
  [ "$st" = running ] && break; sleep 3
done
[ "$st" = running ] && ok "gateway çalışıyor" || bad "gateway: ${st:-yüklü değil}"
hermes profile list 2>/dev/null | grep -E "default|baba" | sed 's/^/    /'

curl -fsS -m 8 -o /dev/null https://api.telegram.org && ok "internet var ($(route get default 2>/dev/null | awk '/interface/{print $2}'))" || bad "internet yok"
tailscale status >/dev/null 2>&1 && ok "tailscale bağlı ($(tailscale ip -4 2>/dev/null))" || bad "tailscale bağlı değil"
[ "$(pmset -g | awk '/autorestart/{print $2}')" = 1 ] && ok "elektrik gelince otomatik açılır" || bad "pmset autorestart kapalı (sudo pmset -a autorestart 1)"

# Telegram'a haber (token ekrana basılmaz)
TOK=$(grep -E '^TELEGRAM_BOT_TOKEN=' ~/.hermes/.env | cut -d= -f2- | tr -d '"'"'")
CH=$(grep -E '^TELEGRAM_HOME_CHANNEL=' ~/.hermes/.env | cut -d= -f2- | tr -d '"'"'")
if [ -n "$TOK" ] && [ -n "$CH" ]; then
  msg="Mini ayakta ✅"; [ $sorun -gt 0 ] && msg="Mini açıldı ama $sorun sorun var ⚠️"
  curl -fsS -m 10 "https://api.telegram.org/bot$TOK/sendMessage" -d chat_id="$CH" -d text="$msg" >/dev/null && ok "telegram'a haber verildi"
fi
[ $sorun -eq 0 ] && echo "HEPSİ TAMAM" || echo "$sorun SORUN"
exit $sorun
