<?php
// Cuando la visita llega por HTTPS, ProEthos tiene que saberlo para armar bien los enlaces de los correos.
if (isset($_SERVER['HTTP_X_FORWARDED_PROTO']) && $_SERVER['HTTP_X_FORWARDED_PROTO'] === 'https') {
    $_SERVER['HTTPS'] = 'on';
}
