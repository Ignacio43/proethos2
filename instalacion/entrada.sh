#!/bin/bash
# Se ejecuta cada vez que arranca el contenedor de ProEthos.
set -euo pipefail
export LANG=C.UTF-8 LC_ALL=C.UTF-8

RAIZ="${RAIZ:-/srv/proethos}"
DB_HOST="${DB_HOST:-db}"
cd "$RAIZ/symphony"

consulta() {
    MYSQL_PWD="$DB_PASSWORD" mysql --default-character-set=utf8 -h "$DB_HOST" -uproethos2 -N proethos2 "$@"
}

# Prepara un valor para YAML: duplica las comillas y los %, que Symfony interpreta.
y() { printf "'%s'" "$(sed "s/'/''/g; s/%/%%/g" <<<"${1:-}")"; }
opcional() { if [ -n "${1:-}" ]; then y "$1"; else printf '~'; fi; }
sql() { sed "s/\\\\/\\\\\\\\/g; s/'/''/g" <<<"$1"; }

# Sin servidor de correo, ProEthos funciona pero no manda avisos.
transporte=smtp
[ -n "${SMTP_SERVIDOR:-}" ] || transporte="'null'"

echo "== Escribiendo la configuracion"
cat > app/config/parameters.yml <<YML
parameters:
    database_driver:   pdo_mysql
    database_host:     '$DB_HOST'
    database_port:     ~
    database_name:     proethos2
    database_user:     proethos2
    database_password: '$DB_PASSWORD'
    mailer_transport:  $transporte
    mailer_host:       $(opcional "${SMTP_SERVIDOR:-}")
    mailer_user:       $(opcional "${SMTP_USUARIO:-}")
    mailer_password:   $(opcional "${SMTP_CLAVE:-}")
    locale:            es_ES
    auth_type:         default
    secret:            '$SECRET'
    private_key:       '$PRIVATE_KEY'
    index_key:         '$INDEX_KEY'
    google.analytics:  ""

swiftmailer:
    port:       $(opcional "${SMTP_PUERTO:-}")
    encryption: $(opcional "${SMTP_SEGURIDAD:-}")
YML
chgrp www-data app/config/parameters.yml
chmod 640 app/config/parameters.yml

# Sin clave de Cloudmersive no se usa el antivirus externo.
printf 'CLOUDMERSIVE_APIKEY=\nCLOUDMERSIVE_MAX_FILESIZE=3\n' > .env

rm -rf app/cache/*

# La relacion entre tipos de archivo y extensiones es lo ultimo que se carga:
# si tiene datos, la base ya esta lista y no se vuelve a tocar.
extensiones() {
    consulta -e 'SELECT COUNT(*) FROM upload_type_upload_type_extension' 2>/dev/null || echo 0
}

if [ "$(extensiones)" = "0" ]; then
    echo "== Creando las tablas"
    php app/console doctrine:schema:update --force --env=prod
    echo "== Cargando los datos iniciales"
    php app/console proethos2:load-database-initial-data --env=prod
    echo "== Error 1: textos en espanol"
    consulta < "$RAIZ/instalacion/correcciones.sql"
    echo "== Datos del comite"
    consulta <<SQL
SET NAMES utf8;
UPDATE configuration SET value='$(sql "$COMITE_NOMBRE")' WHERE \`key\`='committee.name';
UPDATE configuration SET value='$(sql "$COMITE_SIGLAS")' WHERE \`key\`='committee.prefix';
UPDATE configuration SET value='$(sql "$COMITE_CORREO")' WHERE \`key\`='committee.email';
SQL
    echo "== Error 6: extensiones permitidas"
    # El instalador original las borra al final, por eso se cargan de nuevo.
    consulta < fixtures/data_upload_type_upload_type_extension.sql
    if [ "$(extensiones)" = "0" ]; then
        echo "ERROR: no se cargaron las extensiones permitidas." >&2
        exit 1
    fi
else
    echo "== La base ya tiene datos, no se modifica"
fi

echo "== Preparando ProEthos"
php app/console assets:install web --env=prod
php app/console cache:warmup --env=prod
if [ -f app/cache/prod/classes.php ]; then
    (cd ../tools && bash fix-strict-types.sh)
fi
chown -R www-data:www-data app/cache app/logs app/sessions uploads

echo "== ProEthos listo"
exec ${SERVIDOR:-apache2ctl -D FOREGROUND}
