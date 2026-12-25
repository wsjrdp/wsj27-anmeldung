<?php
// Cookies are the same for all ports of a computer, so each environment has a name of its own
$SESSION_NAME = 'MCSESSID_' . preg_replace('/\W/', '_', getenv('ENVIRONMENT_NAME'));
// Ten years, in seconds: no logout after a time without activity, also in SOGo
$SESSION_LIFETIME = 315360000;
