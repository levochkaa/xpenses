#!/bin/zsh
# Publishes site/ (xpenses.su: landing, terms, privacy, support) to the services droplet, where Caddy serves
# /var/www/xpenses.su. Uses SERVICES_SSH_HOST, SERVICES_SSH_USER and SERVICES_SSH_KEY from ~/.env.
set -euo pipefail
cd "$(dirname "$0")/../.."
target="$SERVICES_SSH_USER@$SERVICES_SSH_HOST"
ssh -i "$SERVICES_SSH_KEY" "$target" 'mkdir -p /var/www/xpenses.su'
rsync -az --delete -e "ssh -i $SERVICES_SSH_KEY" site/ "$target:/var/www/xpenses.su/"
ssh -i "$SERVICES_SSH_KEY" "$target" 'chmod -R a+rX /var/www/xpenses.su'
echo "deployed to https://xpenses.su"
