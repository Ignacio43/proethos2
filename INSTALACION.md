# Instalar ProEthos 2

El instalador prepara ProEthos y su base de datos con Docker. Hace unas preguntas y al final muestra la dirección para entrar.

## 1. Descargar el proyecto

En GitHub, elegir la rama `correcciones`, tocar **Code → Download ZIP** y descomprimirlo. Con Git también se puede:

```bash
git clone -b correcciones https://github.com/Ignacio43/proethos2
```

## 2. Instalar

**Windows**

1. Instalar [Docker Desktop](https://www.docker.com/products/docker-desktop/) y abrirlo.
2. Hacer doble clic en `instalar.bat`.

**Ubuntu**

```bash
cd proethos2
bash instalar.sh
```

Si falta Docker, el instalador ofrece instalarlo.

La primera vez puede tardar varios minutos y necesita internet.

## 3. Responder las preguntas

| Pregunta | Qué poner |
|---|---|
| Datos del comité | El nombre y las siglas que llevan los códigos de los protocolos |
| Quién va a entrar | Solo esta computadora, otras personas por internet, u otras personas por la red interna |
| Correo de salida | El servidor SMTP de la institución, un buzón de prueba o ninguno |
| Administrador | El usuario, el correo y la contraseña de la primera cuenta |

### Si van a entrar otras personas

ProEthos necesita HTTPS para que se pueda iniciar sesión. El instalador lo configura:

- **Por internet:** hace falta un dominio que apunte al servidor y los puertos 80 y 443 abiertos. El certificado se obtiene solo.
- **Por la red interna:** alcanza con la IP o el nombre del servidor. El navegador muestra una advertencia, porque el certificado no es de una entidad reconocida.

### Si se elige el buzón de prueba

Los correos no salen a internet. Se ven en http://localhost:8026, solo desde el equipo donde está instalado. Si es un servidor, se abre desde otra computadora con un túnel:

```bash
ssh -L 8026:localhost:8026 usuario@servidor
```

### Si no se configura el correo

ProEthos funciona, pero no envía avisos y los usuarios nuevos no pueden elegir su contraseña.

## Uso diario

ProEthos se prende solo cuando arranca Docker. Estos comandos se usan desde la carpeta `instalacion`:

| Acción | Comando |
|---|---|
| Apagar | `docker compose stop` |
| Prender | `docker compose start` |
| Ver mensajes de error | `docker compose logs app` |

- **Para cambiar el correo o la dirección:** editar `instalacion/.env` y ejecutar otra vez el instalador. Los datos se conservan.
- **Para borrar todo**, incluidos los usuarios, los protocolos y los archivos: `docker compose down -v`. No se puede deshacer.

## Contraseñas y claves

El instalador crea claves distintas en cada instalación y las guarda en `instalacion/.env`, junto con la contraseña del correo. Ese archivo no se sube al repositorio.

**Hay que guardar una copia en un lugar seguro.** Sin esas claves no se pueden leer los datos cifrados.

## Modo de prueba

```bash
bash instalar.sh --prueba
```

En Windows, desde una terminal: `instalar.bat --prueba`.

Instala ProEthos sin preguntar por el comité ni por el correo y agrega un buzón en http://localhost:8026, donde se ven los mensajes sin enviarlos.

## Qué corrige

| Problema de la versión oficial | Cómo se resuelve |
|---|---|
| Los correos en español llegan vacíos | Se completan las 21 plantillas |
| Se rechazan todos los archivos adjuntos | Se cargan de nuevo las extensiones que el instalador original borra |
| Errores en la lista en español y al guardar sin equipo | ProEthos se ejecuta en modo producción, donde esos avisos no interrumpen el uso. El código todavía no está corregido |

## Antes de usarlo con datos reales

- **Faltan corregir problemas de permisos del programa.** Hasta entonces, usar solo datos ficticios y no abrirlo a internet.
- PHP 7.4, Symfony 2.8 y Ubuntu 20.04 ya no tienen soporte oficial gratuito.
- Las pantallas necesitan internet, porque ProEthos descarga sus estilos de otros sitios.
- El instalador no hace copias de seguridad.
