#!/bin/bash
# Crea el primer administrador, si todavía no hay usuarios, y muestra la dirección final.
set -euo pipefail
cd "${RAIZ:-/srv/proethos}/symphony"

cantidad=$(MYSQL_PWD="$DB_PASSWORD" mysql -h "${DB_HOST:-db}" -uproethos2 -N proethos2 -e 'SELECT COUNT(*) FROM user')
if [ "$cantidad" = "0" ]; then
    echo
    echo "=== Datos del administrador"
    while true; do
        read -rp "Usuario (mínimo 5 letras): " usuario
        read -rp "Correo: " correo
        read -rsp "Contraseña (mínimo 8 caracteres, no se ve al escribir): " clave; echo
        read -rsp "Repetir la contraseña: " clave2; echo
        if [ "$clave" != "$clave2" ]; then echo "  Las contraseñas no coinciden."; continue; fi
        salida=$(php app/console proethos2:createsuperuser --env=prod \
            --username="$usuario" --email="$correo" --password="$clave" </dev/null 2>&1 || true)
        [[ "$salida" == *"created successfully"* ]] && break
        echo "  No se pudo crear:"
        grep -E 'ERROR|WARNING' <<<"$salida" || true
    done
fi

echo
echo "Listo. ProEthos está en:"
case ",${COMPOSE_PROFILES:-}," in
    *,web,*) echo "  https://$DIRECCION" ;;
    *) echo "  http://localhost:${PUERTO:-8080}" ;;
esac
case ",${COMPOSE_PROFILES:-}," in
    *,prueba,*) echo "  Buzón de prueba: http://localhost:${PUERTO_CORREO:-8026}" ;;
esac
