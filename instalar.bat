@echo off
rem Instala ProEthos 2 en Windows. Hace falta tener Docker Desktop abierto.
rem Se puede ejecutar de nuevo: conserva la configuracion y los datos.
chcp 65001 >nul
cd /d "%~dp0"

docker info >nul 2>&1
if errorlevel 1 (
    echo.
    echo Docker no responde. Instalar y abrir Docker Desktop, y volver a intentar:
    echo https://www.docker.com/products/docker-desktop/
    goto fin
)

if exist "instalacion\.env" goto preparar
docker volume inspect proethos2_base >nul 2>&1
if errorlevel 1 goto preparar
echo.
echo Ya hay una instalacion con datos, pero falta su archivo instalacion\.env
echo Copiarlo desde la carpeta donde se instalo antes.
goto fin

:preparar
echo Preparando ProEthos. La primera vez puede tardar varios minutos.
docker build --platform linux/amd64 -t proethos2-app -f instalacion/Dockerfile .
if errorlevel 1 goto fallo
docker run --rm -it --platform linux/amd64 -v "%cd%\instalacion:/config" proethos2-app bash /srv/proethos/instalacion/configurar.sh /config/.env %1
if errorlevel 1 goto fallo

cd instalacion
docker compose up -d --wait
if errorlevel 1 (
    docker compose logs --tail 40
    goto fallo
)
docker compose exec -u www-data app bash /srv/proethos/instalacion/administrador.sh
goto fin

:fallo
echo.
echo No se pudo completar la instalacion. Copiar los mensajes de arriba para pedir ayuda.

:fin
echo.
pause
