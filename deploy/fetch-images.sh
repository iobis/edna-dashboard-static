#!/bin/sh
# Fetch the species and front page photos (not in git) from the deployed site for local development.
# Usage: deploy/fetch-images.sh [user@host]
set -e
HOST=${1:-root@portal.obis.org}
SRC=/var/www/edna-dashboard-static
cd "$(dirname "$0")/.."
mkdir -p public/images/gallery public/images/front_gallery
rsync -az "$HOST:$SRC/images/gallery/" public/images/gallery/
rsync -az "$HOST:$SRC/images/front_gallery/" public/images/front_gallery/
