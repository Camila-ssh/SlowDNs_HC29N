#!/usr/bin/env bash
set -euo pipefail

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail 'Ejecuta como root: sudo bash setup.sh'
[ "$(uname -s)" = Linux ] || fail 'Se requiere Linux con systemd'
[ "$(uname -m)" = x86_64 ] || fail 'Este paquete solo es para x86_64/AMD64'
[ -d /run/systemd/system ] || fail 'systemd debe estar activo'
command -v apt-get >/dev/null || fail 'Este instalador automatico requiere Debian/Ubuntu con apt-get'

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl tar iproute2 iptables

target=/root/slowdns
[ ! -L "$target" ] || fail 'La carpeta de instalacion no debe ser un enlace simbolico'
if [ -e "$target" ]; then
    [ -d "$target" ] || fail 'La ruta de instalacion no es una carpeta'
    read -r owner mode <<< "$(stat -Lc '%u %a' "$target")"
    [[ "$owner" = 0 && "$mode" =~ ^[0-7]{3,4}$ ]] && (( (8#$mode & 022) == 0 )) ||
        fail 'La carpeta debe pertenecer a root y no permitir escritura a otros usuarios'
fi
for file in slowdns install.sh slowdns.env server.key server.pub; do
    [ ! -L "$target/$file" ] || fail "No se admiten enlaces simbolicos: $file"
done

stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
curl -fL --retry 3 -o "$stage/package.tar.gz" \
    https://raw.githubusercontent.com/Camila-ssh/SlowDNs_HC29N/main/slowdns-linux-amd64.tar.gz
tar -xzf "$stage/package.tar.gz" -C "$stage" slowdns install.sh
[ -f "$stage/slowdns" ] && [ ! -L "$stage/slowdns" ] || fail 'Ejecutable no valido'
[ -f "$stage/install.sh" ] && [ ! -L "$stage/install.sh" ] || fail 'Instalador no valido'
bash -n "$stage/install.sh"

# Stop with the old installer still in place, so its network hooks can run.
fragment="$(systemctl show slowdns.service --property=FragmentPath --value)"
if [ -n "$fragment" ]; then
    [ "$fragment" = /etc/systemd/system/slowdns.service ] &&
        [ ! -L "$fragment" ] &&
        grep -Fxq "WorkingDirectory=$target" "$fragment" &&
        grep -Fxq "EnvironmentFile=$target/slowdns.env" "$fragment" ||
        fail 'El servicio existente no corresponde a esta carpeta; revisalo antes de actualizar'
    [ -f "$target/slowdns.env" ] && [ -s "$target/server.key" ] && [ -s "$target/server.pub" ] ||
        fail 'Faltan configuracion o claves; revisa la instalacion existente'
    systemctl stop slowdns.service
fi

install -d -m 700 "$target"
install -m 755 "$stage/slowdns" "$target/slowdns"
install -m 700 "$stage/install.sh" "$target/install.sh"
bash "$target/install.sh" install
