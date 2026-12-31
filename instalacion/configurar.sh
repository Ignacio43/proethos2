#!/bin/bash
# Hace las preguntas de la instalación y guarda las respuestas en .env.
# Se ejecuta dentro de un contenedor, así funciona igual en Windows, Mac y Linux.
set -euo pipefail
ARCHIVO="${1:-/config/.env}"
MODO="${2:-}"

[ -f "$ARCHIVO" ] && exit 0

preguntar() { # variable, texto, valor por defecto
    local r
    read -rp "$2${3:+ [$3]}: " r || { echo; echo "Instalación cancelada."; exit 1; }
    r="${r%$'\r'}"
    printf -v "$1" '%s' "${r:-${3:-}}"
}
obligatorio() {
    while true; do
        preguntar "$@"
        case "${!1}" in
            "") echo "  Este dato es obligatorio." ;;
            *"'"*) echo "  No puede tener comillas simples." ;;
            *) return ;;
        esac
    done
}
correo_valido() {
    while true; do
        obligatorio "$@"
        [[ "${!1}" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] && return
        echo "  Escribir un correo válido."
    done
}
hexa() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }

DIRECCION=localhost CERTIFICADO='' PERFILES=''
COMITE_NOMBRE='Comité de Ética en Investigación' COMITE_SIGLAS=CEI COMITE_CORREO=comite@prueba.test
SMTP_SERVIDOR='' SMTP_PUERTO='' SMTP_SEGURIDAD='' SMTP_USUARIO='' SMTP_CLAVE=''

if [ "$MODO" = "--prueba" ]; then
    PERFILES=prueba SMTP_SERVIDOR=correo SMTP_PUERTO=1025
else
    echo
    echo "=== 1. Datos del comité"
    obligatorio COMITE_NOMBRE "Nombre del comité" "$COMITE_NOMBRE"
    while true; do
        obligatorio COMITE_SIGLAS "Siglas para el código de los protocolos" "$COMITE_SIGLAS"
        [[ "$COMITE_SIGLAS" =~ ^[A-Za-z0-9-]{1,10}$ ]] && break
        echo "  Hasta 10 letras o números, sin espacios."
    done

    echo
    echo "=== 2. Quién va a entrar"
    echo "  1) Solo esta computadora"
    echo "  2) Otras personas, por internet (hace falta un dominio que apunte a este servidor)"
    echo "  3) Otras personas, solo por la red interna"
    while true; do
        preguntar opcion "Elegir 1, 2 o 3" 1
        case "$opcion" in
            1) break ;;
            2|3)
                while true; do
                    obligatorio DIRECCION "Dominio o IP del servidor, sin https" ""
                    [[ "$DIRECCION" =~ ^[A-Za-z0-9.-]+$ ]] && break
                    echo "  Escribir solo la dirección, por ejemplo proethos.ejemplo.org"
                done
                PERFILES=web
                [ "$opcion" = 3 ] && CERTIFICADO='tls internal'
                break ;;
            *) echo "  Escribir 1, 2 o 3." ;;
        esac
    done

    echo
    echo "=== 3. Correo de salida"
    echo "ProEthos lo usa para los avisos y para que cada usuario elija su contraseña."
    echo "  1) Servidor de correo real"
    echo "  2) Buzón de prueba: los correos no salen, se ven en una página de este equipo"
    echo "  3) Ninguno por ahora"
    while true; do
        preguntar tipo "Elegir 1, 2 o 3" 1
        [[ "$tipo" =~ ^[123]$ ]] && break
        echo "  Escribir 1, 2 o 3."
    done
    if [ "$tipo" = 1 ]; then
        correo_valido COMITE_CORREO "Correo del comité, desde el que salen los avisos" ""
        obligatorio SMTP_SERVIDOR "Servidor SMTP (por ejemplo smtp.ejemplo.org)" ""
        while true; do
            obligatorio SMTP_PUERTO "Puerto" 587
            [[ "$SMTP_PUERTO" =~ ^[0-9]+$ ]] && break
            echo "  Tiene que ser un número."
        done
        case "$SMTP_PUERTO" in 465) sugerida=ssl ;; 25) sugerida=ninguna ;; *) sugerida=tls ;; esac
        while true; do
            preguntar SMTP_SEGURIDAD "Seguridad: tls, ssl o ninguna" "$sugerida"
            case "$SMTP_SEGURIDAD" in tls|ssl) break ;; ninguna) SMTP_SEGURIDAD=''; break ;; esac
        done
        preguntar SMTP_USUARIO "Usuario SMTP (vacío si no usa)" "$COMITE_CORREO"
        while true; do
            read -rsp "Contraseña SMTP (no se ve al escribir): " SMTP_CLAVE || exit 1
            SMTP_CLAVE="${SMTP_CLAVE%$'\r'}"; echo
            [[ "$SMTP_CLAVE" != *"'"* ]] && break
            echo "  No puede tener comillas simples."
        done
    else
        COMITE_CORREO="comite@$DIRECCION"
        [ "$DIRECCION" = localhost ] && COMITE_CORREO=comite@prueba.test
        if [ "$tipo" = 2 ]; then
            PERFILES="${PERFILES:+$PERFILES,}prueba" SMTP_SERVIDOR=correo SMTP_PUERTO=1025
        else
            echo "  Sin correo, ProEthos no manda avisos y los usuarios nuevos no pueden elegir su contraseña."
        fi
    fi
fi

umask 077
cat > "$ARCHIVO" <<ENV
# Configuración de ProEthos. No compartir ni borrar: tiene las claves de los datos.
# Después de cambiar algo, ejecutar otra vez el instalador.
COMPOSE_PROFILES=$PERFILES
PUERTO=8080
PUERTO_CORREO=8026
DIRECCION='$DIRECCION'
CERTIFICADO='$CERTIFICADO'

# Correo de salida. Con SMTP_SERVIDOR vacío no se envían correos.
SMTP_SERVIDOR='$SMTP_SERVIDOR'
SMTP_PUERTO='$SMTP_PUERTO'
SMTP_SEGURIDAD='$SMTP_SEGURIDAD'
SMTP_USUARIO='$SMTP_USUARIO'
SMTP_CLAVE='$SMTP_CLAVE'

# Se usan solo la primera vez. Después se cambian en Administración del sistema, Configuraciones.
COMITE_NOMBRE='$COMITE_NOMBRE'
COMITE_SIGLAS='$COMITE_SIGLAS'
COMITE_CORREO='$COMITE_CORREO'

# Claves propias de esta instalación. No cambiar.
DB_PASSWORD=$(hexa)
DB_ROOT_PASSWORD=$(hexa)
SECRET=$(hexa)
PRIVATE_KEY='$(head -c 32 /dev/urandom | base64 | tr -d '\n')'
INDEX_KEY='$(head -c 24 /dev/urandom | base64 | tr -d '\n')'
ENV
