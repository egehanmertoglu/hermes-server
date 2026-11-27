#!/bin/bash
# Adım 5 — laptoptan rsync bittikten sonra çalıştır. Gizli değer YAZDIRMAZ.
# Kullanım: bash ~/hermes-server/adim5-dogrula.sh            (sadece kontrol)
#           bash ~/hermes-server/adim5-dogrula.sh --uygula   (uv sync + gateway servis kurulumu)
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
UYGULA=false; [ "$1" = "--uygula" ] && UYGULA=true
H="$HOME/.hermes"; sorun=0
ok(){ echo "  ✓ $*"; }; bad(){ echo "  ✗ $*"; sorun=$((sorun+1)); }

echo "== 1. Kopyalanan dosyalar =="
for p in "$H/config.yaml" "$H/.env" "$H/skills" "$H/plugins" "$H/memories" "$H/state.db" \
         "$HOME/ajan-ordusu" "$HOME/ai-video-ordusu" "$HOME/esnaf-ordusu"; do
  [ -e "$p" ] && ok "$p" || bad "$p yok"
done

echo "== 2. .env anahtarları (sadece var/yok) =="
for k in ANTHROPIC_API_KEY TELEGRAM_BOT_TOKEN TELEGRAM_ALLOWED_USERS; do
  if grep -qE "^${k}=.+" "$H/.env" 2>/dev/null; then ok "$k tanımlı"; else bad "$k yok"; fi
done
au=$(grep -E '^TELEGRAM_ALLOWED_USERS=' "$H/.env" 2>/dev/null | cut -d= -f2- | tr -d '"'"'"' ')
n=$(echo "$au" | tr ',' '\n' | grep -c .)
[ "$n" = "1" ] && ok "ALLOWED_USERS tek kullanıcı" || bad "ALLOWED_USERS kullanıcı sayısı: $n (1 olmalı)"

echo "== 3. Model / sağlayıcı =="
sed -n '/^model:/,/^[a-z]/p' "$H/config.yaml" | grep -E '^\s+(default|provider):'
sed -n '/^model:/,/^[a-z]/p' "$H/config.yaml" | grep -q 'claude-opus-5-5' && ok "model claude-opus-5-5" || bad "model claude-opus-5-5 değil"
sed -n '/^model:/,/^[a-z]/p' "$H/config.yaml" | grep -qE 'provider:\s*"?anthropic' && ok "sağlayıcı anthropic" || bad "sağlayıcı anthropic değil"

echo "== 4. Plugin / skill =="
pl=$(hermes plugins list 2>&1); sk=$(hermes skills list 2>&1)
for x in ponytail wire claude-mem; do
  echo "$pl$sk" | grep -qi "$x" && ok "$x görünüyor" || bad "$x yok"
done

echo "== 5. Claude CLI =="
command -v claude && claude --version
claude auth status 2>/dev/null | grep -q '"loggedIn": true' && ok "claude girişli" || bad "claude giriş yapılmamış (terminalde: claude)"

echo "== 6. Projeler =="
for d in ajan-ordusu ai-video-ordusu esnaf-ordusu; do
  [ -f "$HOME/$d/pyproject.toml" ] || { echo "  - $d: pyproject yok, atlandı"; continue; }
  if $UYGULA; then (cd "$HOME/$d" && uv sync 2>&1 | tail -1) && ok "$d uv sync" || bad "$d uv sync hata"; fi
done
(cd "$HOME/ajan-ordusu" 2>/dev/null && uv run python -m market --help >/dev/null 2>&1) && ok "ajan-ordusu: python -m market --help" || bad "ajan-ordusu market --help çalışmadı"

echo "== 7. Cron (laptoptan gelen) =="
hermes cron list 2>&1 | head -30

echo "== 8. Gateway servisi =="
if $UYGULA; then hermes gateway install 2>&1 | tail -5; fi
launchctl print "gui/$(id -u)/ai.hermes.gateway" 2>/dev/null | grep -E '^\s+state =' || bad "launchd'de ai.hermes.gateway yok"
hermes gateway status 2>&1 | tail -8

echo; echo "Sorun sayısı: $sorun"
