#!/bin/sh
# Starts Mailcatcher with the menu in its page
set -e
cd "$(dirname "$(gem which mail_catcher)")/.."
sed -i 's#^<head>$#<head><script src="/wsj-menu.js" defer></script>#' views/index.erb
grep -q wsj-menu.js views/index.erb || echo "The page of Mailcatcher has changed, it does not show the menu" >&2
ln -sf /menu/menu.js public/wsj-menu.js
ln -sf /components.json public/wsj-components.json
exec mailcatcher -f --ip 0.0.0.0
