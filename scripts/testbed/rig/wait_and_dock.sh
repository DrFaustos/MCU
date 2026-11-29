#!/usr/bin/env bash
# Ждём артефакт релиза HEAD-пробой ссылки (без JSON-API: 60/ч лимит), затем
# перезакачка + полный док. Серия задаётся окружением:
#   TAGPAT=v0.3.6-sip ASSETNAME=MCU-sip-debug ASSETPREFIX=MCU-sip bash tmp/rig/wait_and_dock.sh
# (дефолт — h323). 200 на ассете == B&R job отработал, релиз опубликован.
set -u
cd "$(dirname "$0")/../.."
TAG="${TAGPAT:-v0.3.7-h323}"
ASSET="${ASSETNAME:-MCU-h323-debug}"
PREFIX="${ASSETPREFIX:-MCU-h323}"
URL="https://github.com/DrFaustos/MCU/releases/download/$TAG/$ASSET"
for i in $(seq 1 90); do
  code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 25 -I -L "$URL")
  echo "[watch] #$i HEAD ${code} ($(date +%H:%M:%S))"
  [ "$code" = "200" ] && break
  sleep 45
done
[ "${code:-0}" = "200" ] || { echo "[watch] ТАЙМАУТ: $URL не отдаёт 200 за ~68 мин"; exit 1; }
rm -f "tmp/rig/bin/$ASSET"
for p in /tmp/_MEI*; do pgrep -x "$ASSET" >/dev/null || rm -rf "$p"; done
echo "[watch] запуск дока на $TAG ($ASSET)"
RIG_ASSET_PREFIX="$PREFIX" RIG_EXPECTED_VERSION="${TAG#v}" \
  python3 -u scripts/testbed/live_selftest_rig.py
