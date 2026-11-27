#!/bin/sh
# One-time: issue the sloppylab.org certificate with rawa's certbot setup, then switch nginx to the HTTPS config.
# Run only after sloppylab.org and www.sloppylab.org resolve to rawa1 (46.224.122.45). rawa-certbot renews it after.
set -eu
cd "$(dirname "$0")"
for h in sloppylab.org www.sloppylab.org; do
  ip=$(dig +short @1.1.1.1 "$h" A | tail -1)
  [ "$ip" = 46.224.122.45 ] || { echo "$h -> '$ip', not rawa1 yet"; exit 1; }
done
ssh rawa1 'docker run --rm -v /opt/rawa/certbot/www:/var/www/certbot -v /opt/rawa/certbot/certs:/etc/letsencrypt \
  certbot/certbot:v5.10.0 certonly --webroot --webroot-path=/var/www/certbot --non-interactive --agree-tos \
  --keep-until-expiring -d sloppylab.org -d www.sloppylab.org'
scp -q sloppylab-https.conf rawa1:/opt/rawa/nginx/conf.d/sloppylab.conf.new
ssh rawa1 'cd /opt/rawa/nginx/conf.d && cp sloppylab.conf sloppylab.conf.http && mv sloppylab.conf.new sloppylab.conf &&
  if docker exec rawa-nginx nginx -t -q; then docker exec rawa-nginx nginx -s reload && echo https-on;
  else mv sloppylab.conf.http sloppylab.conf; echo "nginx -t failed, rolled back"; exit 1; fi'
curl -sI https://sloppylab.org/ | head -1
