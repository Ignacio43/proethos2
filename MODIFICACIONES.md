# Modificaciones sobre ProEthos 2

Versión modificada de ProEthos 2 (commit oficial f6bf198), solo para pruebas.

| Archivo | Cambio | Motivo |
|---|---|---|
| symphony/app/config/config_dev.yml | Correo por el puerto 1025, sin cifrado | Usar el buzón de prueba Mailpit |
| symphony/app/config/config_dev.yml | strict_variables: false | Error rolesSlug al abrir el login |
