#!/bin/bash
# Telegram tek seferlik kurulum (mini'de, Ghostty'de çalıştır): bash ~/hermes-server/telegram-kur.sh [profil]
# Profil verilirse (ör. baba): /start yazan kişi o profilin tek izinli kullanıcısı olur.
# Token sohbete/ekrana yazılmaz: gizli okunur, sadece ~/.hermes/.env'e (600) gider.
set -euo pipefail
export PATH=/opt/homebrew/bin:$HOME/.local/bin:$PATH
PROF=${1:-}
ENV=~/.hermes/${PROF:+profiles/$PROF/}.env
[ -f "$ENV" ] || { echo "Profil yok: $ENV"; exit 1; }
echo "1) Telegram'da @BotFather -> /newbot -> token'ı kopyala."
read -rsp "Token'ı yapıştır (görünmez), Enter: " TOK; echo
[[ "$TOK" =~ ^[0-9]+:[A-Za-z0-9_-]{30,}$ ]] || { echo "Token biçimi yanlış"; exit 1; }
curl -fsS "https://api.telegram.org/bot$TOK/getMe" | grep -q '"ok":true' || { echo "Token geçersiz"; exit 1; }
echo "2) Şimdi botu KULLANACAK KİŞİ telefondan yeni bota /start yazsın. 3 dk bekliyorum..."
UID_=""
for _ in $(seq 1 90); do
  UID_=$(curl -fsS "https://api.telegram.org/bot$TOK/getUpdates" | python3 -c 'import json,sys
r=json.load(sys.stdin)["result"]; m=[u["message"]["from"]["id"] for u in r if "message" in u]; print(m[-1] if m else "")')
  [ -n "$UID_" ] && break; sleep 2
done
[ -n "$UID_" ] || { echo "/start gelmedi, tekrar çalıştır"; exit 1; }
cp "$ENV" "$ENV.bak-telegram"
grep -vE '^(TELEGRAM_BOT_TOKEN|TELEGRAM_ALLOWED_USERS|TELEGRAM_HOME_CHANNEL)=' "$ENV.bak-telegram" > "$ENV"
printf 'TELEGRAM_BOT_TOKEN=%s\nTELEGRAM_ALLOWED_USERS=%s\nTELEGRAM_HOME_CHANNEL=%s\n' "$TOK" "$UID_" "$UID_" >> "$ENV"
chmod 600 "$ENV"
[ -z "$PROF" ] && for j in bekci-gun bekci-aksam nabiz; do
  id=$(hermes cron list 2>&1 | grep -B1 "Name: *$j\$" | head -1 | awk '{print $1}')
  [ -n "$id" ] && hermes cron edit "$id" --deliver telegram >/dev/null && echo "cron $j -> telegram"
done
hermes gateway restart
sleep 8
hermes gateway status | head -3
curl -fsS "https://api.telegram.org/bot$TOK/sendMessage" -d chat_id="$UID_" -d text="✅ Mini bağlandı. Bana yaz, Hermes cevaplar." >/dev/null && echo "Test mesajı gönderildi (kullanıcı id $UID_ = tek izinli kişi)."
