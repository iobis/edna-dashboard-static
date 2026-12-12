#!/bin/sh
# Build and deploy the static dashboard to the OBIS portal server.
# Usage: deploy/deploy.sh [user@host]
set -e
HOST=${1:-root@portal.obis.org}
DEST=/var/www/edna-dashboard-static

cd "$(dirname "$0")/.."
npm run build

# App, data and small assets (photos excluded, so a checkout without them never deletes them remotely)
rsync -az --delete --exclude 'images/gallery/' --exclude 'images/front_gallery/' dist/ "$HOST:$DEST/"

# Photos, only if present locally (not in git)
for d in gallery front_gallery; do
  if [ -d "public/images/$d" ] && [ -n "$(ls -A "public/images/$d")" ]; then
    rsync -az "public/images/$d/" "$HOST:$DEST/images/$d/"
  fi
done
echo "Deployed to $HOST:$DEST"
