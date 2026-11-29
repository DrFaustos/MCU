#!/usr/bin/env bash
# Реконструируемые рецепты риг-образов (рецепт зафиксирован 2026-11-29, когда
# ad-hoc образ mcu-rig-app был удалён для экономии 2.8GB — восстанавливается
# этим скриптом, история образов послужила первоисточником).
#
#   mcu-rig-app         — production-стек без PipeWire: pjsua2 (сборка из
#                         scripts/install_pjsua2.sh, PJSIP 2.16, чистый ALSA).
#   mcu-rig-app-pwalsa  — то же + pipewire-alsa + libasound2-plugins +
#                         pulseaudio-utils: риг, на котором доказан корень
#                         «Linux без звука» (пути модулей libasound) и фикс
#                         ALSA_PLUGIN_DIR. Монтируется с нативным сокетом
#                         PipeWire: --userns=keep-id --user 1000:1000
#                         -v $XDG_RUNTIME_DIR/pipewire-0 ... (peer-cred).
#
# Запуск из корня репозитория: bash scripts/testbed/build_rig_images.sh [app|pwalsa|all]
set -euo pipefail
TARGET="${1:-all}"
cd "$(dirname "$0")/../.."

common() {
  cat > /tmp/rig.Containerfile <<'EOF'
FROM python:3.12-slim
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends xvfb x11-utils && rm -rf /var/lib/apt/lists/*
COPY requirements.txt /src/requirements.txt
COPY scripts/install_pjsua2.sh /src/scripts/install_pjsua2.sh
RUN pip install --no-cache-dir -r /src/requirements.txt
RUN chmod +x /src/scripts/install_pjsua2.sh && PJSIP_VERSION=2.16 /src/scripts/install_pjsua2.sh "$(which python3)" \
    && python3 -c "import pjsua2; print('pjsua2 OK')"
EOF
}

build_app() {
  common
  podman build -f /tmp/rig.Containerfile -t localhost/mcu-rig-app:latest .
}

build_pwalsa() {
  [ "$(podman images -q localhost/mcu-rig-app:latest)" ] || build_app
  common
  cat >> /tmp/rig.Containerfile <<'EOF'
USER root
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends pipewire-alsa libasound2-plugins pulseaudio-utils && rm -rf /var/lib/apt/lists/*
EOF
  podman build -f /tmp/rig.Containerfile -t localhost/mcu-rig-app-pwalsa:latest .
}

case "$TARGET" in
  app) build_app ;;
  pwalsa) build_pwalsa ;;
  all) build_app; build_pwalsa ;;
  *) echo "usage: $0 [app|pwalsa|all]"; exit 2 ;;
esac
