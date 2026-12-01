#!/bin/sh
# One-time: serve rat.sloppylab.org from rawa1. Puts the HTTP config in place, issues the certificate with rawa's certbot
# setup, then switches nginx to the HTTPS config; a config nginx -t rejects is rolled back. rawa-certbot renews it after.
# Needs the rat-panel container on the rawa compose network (RawaWorld/rat panel/deploy.sh with panel.docker_network).
set -eu
cd "$(dirname "$0")"
ip=$(dig +short @1.1.1.1 rat.sloppylab.org A | tail -1)
[ "$ip" = 46.224.122.45 ] || { echo "rat.sloppylab.org -> '$ip', not rawa1 yet"; exit 1; }
swap() {  # swap <local conf>: install it as rat.conf, keep the old one if nginx rejects it
  scp -q "$1" rawa1:/opt/rawa/nginx/conf.d/rat.conf.new
  ssh rawa1 'cd /opt/rawa/nginx/conf.d && { [ -f rat.conf ] && cp rat.conf rat.conf.prev || rm -f rat.conf.prev; } &&
    mv rat.conf.new rat.conf &&
    if docker exec rawa-nginx nginx -t -q; then docker exec rawa-nginx nginx -s reload;
    else if [ -f rat.conf.prev ]; then mv rat.conf.prev rat.conf; else rm -f rat.conf; fi; echo "nginx -t failed, rolled back"; exit 1; fi'
}
swap rat.conf
ssh rawa1 'docker run --rm -v /opt/rawa/certbot/www:/var/www/certbot -v /opt/rawa/certbot/certs:/etc/letsencrypt \
  certbot/certbot:v5.10.0 certonly --webroot --webroot-path=/var/www/certbot --non-interactive --agree-tos \
  --keep-until-expiring -d rat.sloppylab.org'
swap rat-https.conf
curl -s -o /dev/null -w "https://rat.sloppylab.org/ %{http_code}\n" https://rat.sloppylab.org/  # GET: the panel answers HEAD with 501
