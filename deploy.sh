#!/bin/sh
# Deploy the landing page to rawa1: copy the files; the sloppylab-web container serves them read-only.
set -eu
cd "$(dirname "$0")"
rsync -az --delete --exclude .git --exclude deploy --exclude deploy.sh --exclude CNAME --exclude .gitignore \
  ./ rawa1:/opt/sloppylab.org/
echo "deployed: $(git rev-parse --short HEAD)"
