<?php
// The addresses of all mailboxes as JSON. Dovecot knows them, with and without Mailcow
$options = [
    'method' => 'POST',
    'header' => [
        'Content-Type: application/json',
        'Authorization: X-Dovecot-API ' . base64_encode('wsj-development'),
    ],
    'content' => json_encode([['user', ['userMask' => ['*']], '']]),
];
$answer = file_get_contents('http://dovecot:8080/doveadm/v1', false, stream_context_create(['http' => $options]));
$users = json_decode((string) $answer, true)[0][1]['userList'] ?? [];
$mailboxes = array_filter($users, fn($user) => !str_ends_with($user, '@mailcow.local'));
sort($mailboxes);

header('Content-Type: application/json');
header('Cache-Control: no-store');
echo json_encode($mailboxes);
