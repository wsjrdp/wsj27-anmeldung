<?php
// Signs in as admin without a password. SOGo still shows the mailbox of the second login
require_once $_SERVER['DOCUMENT_ROOT'] . '/inc/prerequisites.inc.php';

if (($_SESSION['mailcow_cc_role'] ?? '') !== 'admin') {
    unset($_SESSION['dual-login'], $_SESSION['iam_token'], $_SESSION['iam_refresh_token']);
    if (($_SESSION['mailcow_cc_role'] ?? '') === 'user') {
        $_SESSION['dual-login'] = ['username' => $_SESSION['mailcow_cc_username'], 'role' => 'user'];
    }
    session_regenerate_id(true);
    $_SESSION['mailcow_cc_username'] = 'admin';
    $_SESSION['mailcow_cc_role'] = 'admin';
}
header('Location: /admin/dashboard');
