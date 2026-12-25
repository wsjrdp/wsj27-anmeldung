<?php
// Signs in to a mailbox without its password, and opens it in SOGo
require_once $_SERVER['DOCUMENT_ROOT'] . '/inc/prerequisites.inc.php';

$mailbox = strtolower(trim($_GET['mailbox'] ?? ''));
$statement = $pdo->prepare('SELECT 1 FROM mailbox WHERE username = ?');
$statement->execute([$mailbox]);
if (!$statement->fetch()) {
    http_response_code(404);
    exit('There is no mailbox ' . htmlspecialchars($mailbox));
}

unset($_SESSION['dual-login'], $_SESSION['sogo-sso-user-allowed'], $_SESSION['pending_pw_update'], $_SESSION['pending_tfa_setup']);
// Mailcow ends the session if these tokens of Keycloak belong to another mailbox
unset($_SESSION['iam_token'], $_SESSION['iam_refresh_token']);
set_user_loggedin_session($mailbox);
header('Location: ' . (getenv('SKIP_SOGO') === 'n' ? '/SOGo/so/' : '/user'));
