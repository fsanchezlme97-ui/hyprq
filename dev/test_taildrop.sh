#!/usr/bin/env bash
# Pruebas de Taildrop en scripts/hq-vpn (tailscale targets · json · send · receive) con un «tailscale» falso:
# nunca toca el daemon real (recibir vaciaría tu bandeja de entrada de verdad).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home/.config/hyprq" "$T/home/Descargas" "$T/fix"
fail=0; check() { if [ "$2" = "$3" ]; then :; else echo "✗ $1: esperaba «$3», salió «$2»"; fail=1; fi; }

cat > "$T/bin/tailscale" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$FAKE/calls"
case "$1 $2" in
  "file cp")
    [ "$3" = --targets ] && { printf '100.64.0.1\tportatil\n100.64.0.2\tmovil\toffline; last seen 2h ago\n'; exit 0; }
    exit 0 ;;
  "file get")
    d="${!#}"; printf 'hola' > "$d/foto.jpg"
    echo '{"taildropReceive": false}' > "$HOME/.config/hyprq/settings.json"; exit 0 ;;
  "status --json")
    echo '{"BackendState":"Stopped","Self":{"TailscaleIPs":["100.64.0.9"]},"CurrentTailnet":{"Name":"ejemplo"},"Peer":{"a":{"Online":true,"HostName":"salida","DNSName":"salida.ejemplo.ts.net.","ExitNodeOption":true,"ExitNode":true,"TailscaleIPs":["100.64.0.3"]}}}' ;;
esac
EOF
printf '#!/bin/sh\nexit 0\n' > "$T/bin/systemctl"
printf '#!/bin/sh\necho "$HOME/Descargas"\n' > "$T/bin/xdg-user-dir"
printf '#!/bin/sh\necho "$*" >> "$FAKE/avisos"\n' > "$T/bin/notify-send"
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH" HOME="$T/home" FAKE="$T" XDG_RUNTIME_DIR="$T"
V="$ROOT/scripts/hq-vpn"

check "targets" "$("$V" tailscale targets | jq -c .)" '[{"ip":"100.64.0.1","name":"portatil","online":true},{"ip":"100.64.0.2","name":"movil","online":false}]'
check "json" "$("$V" tailscale json | jq -c '[.state, .ip, .exitNode]')" '["Stopped","100.64.0.9","salida"]'

mkdir "$T/fix/carpeta"; printf x > "$T/fix/a b.txt"
"$V" tailscale send portatil "$T/fix/carpeta" >/dev/null 2>&1; check "send rechaza carpetas" "$?" 1
check "send no llama a tailscale con una carpeta" "$(grep -c 'file cp /' "$T/calls")" 0
"$V" tailscale send portatil "$T/fix/a b.txt"; check "send" "$?" 0
check "send: orden" "$(grep 'file cp /' "$T/calls")" "file cp $T/fix/a b.txt portatil:"

# Recibir: sin socket de tailscaled espera con «file get --wait»; con él, con curl en la API local
printf viejo > "$T/home/Descargas/foto.jpg"
HQ_TS_SOCK="$T/no-hay" timeout 10 "$V" tailscale receive; check "receive termina con taildropReceive false" "$?" 0
check "receive (file get --wait)" "$(grep -c 'file get --wait' "$T/calls")" 1
check "receive no pisa" "$(cat "$T/home/Descargas/foto.jpg")" viejo
check "receive deja la copia con otro nombre" "$(cat "$T/home/Descargas/foto (1).jpg" 2>/dev/null)" hola
sleep 0.3; check "receive avisa" "$(grep -c 'Recibido por Taildrop foto (1).jpg' "$T/avisos")" 1
printf '#!/bin/sh\necho "curl $*" >> "$FAKE/calls"; echo %s\n' "'[{\"Name\":\"foto.jpg\"}]'" > "$T/bin/curl"; chmod +x "$T/bin/curl"
: > "$T/sock"; rm -f "$T/home/.config/hyprq/settings.json"
HQ_TS_SOCK="$T/sock" timeout 10 "$V" tailscale receive; check "receive con curl termina" "$?" 0
check "receive espera con curl" "$(grep -c '^curl .*localapi/v0/files' "$T/calls")" 1
check "receive con curl entrega" "$(cat "$T/home/Descargas/foto (2).jpg" 2>/dev/null)" hola

[ "$fail" = 0 ] && echo "ok"
exit "$fail"
