#!/bin/bash
# Instala ProEthos 2 en Ubuntu, otro Linux o Mac. En Windows usar instalar.bat.
# Se puede ejecutar de nuevo: conserva la configuración y los datos.
#   ./instalar.sh            instalación normal
#   ./instalar.sh --prueba   sin preguntas y con un buzón que no envía los correos
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

error() { echo; echo "ERROR: $*" >&2; exit 1; }

if ! command -v docker >/dev/null; then
    command -v apt-get >/dev/null || error "Falta Docker. Instalarlo desde https://docs.docker.com/get-docker/"
    read -rp "Falta Docker. ¿Instalarlo ahora? (s/n): " r
    [[ "$r" =~ ^[sS] ]] || exit 1
    sudo apt-get update
    sudo apt-get install -y docker.io docker-compose-v2 docker-buildx
fi

D="docker"
if ! docker info >/dev/null 2>&1; then
    sudo docker info >/dev/null 2>&1 || error "Docker no responde. Abrir Docker Desktop, o en Linux ejecutar: sudo systemctl start docker"
    D="sudo docker"
fi
$D compose version >/dev/null 2>&1 || error "Falta Docker Compose. En Ubuntu: sudo apt install docker-compose-v2"

if [ ! -f instalacion/.env ] && $D volume inspect proethos2_base >/dev/null 2>&1; then
    # Con claves nuevas no se podría leer una base que ya existe.
    error "Ya hay una instalación con datos, pero falta su archivo instalacion/.env.
Copiarlo desde la carpeta donde se instaló antes."
fi

echo "Preparando ProEthos. La primera vez puede tardar varios minutos."
$D build --platform linux/amd64 -t proethos2-app -f instalacion/Dockerfile .
$D run --rm -it --platform linux/amd64 --user "$(id -u):$(id -g)" -v "$PWD/instalacion:/config" \
    proethos2-app bash /srv/proethos/instalacion/configurar.sh /config/.env "${1:-}"

cd instalacion
if ! $D compose up -d --wait; then
    $D compose logs --tail 40 || true
    error "ProEthos no arrancó. Arriba están los últimos mensajes."
fi
$D compose exec -u www-data app bash /srv/proethos/instalacion/administrador.sh
