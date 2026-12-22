#!/bin/bash
# Memory, processor time and answer times under load, for the bots given:
#   run.sh <oreobot> <parity tool> lifecycle && bench.sh <bench> <rounds> <bot> [bot ...]
# Run it after run.sh in the same container, which sets up the local API hosts.
# DROP=drop cuts the gateway connection after each round. Needs nginx and gawk.
set -eu
bench=$(realpath "$1"); rounds=$2; shift 2
here=$(cd "$(dirname "$0")" && pwd)
# nginx keeps connections open and speaks HTTP/2, as Discord does.
mkdir -p /tmp/bench-nginx
cat > /tmp/bench-nginx/conf <<'CONF'
worker_processes 2; daemon off; pid /tmp/bench-nginx/pid; error_log /dev/null;
events { worker_connections 4096; }
http {
  access_log off;
  server {
    listen 443 ssl; http2 on; keepalive_requests 1000000;
    ssl_certificate /tmp/parity-tls/all.pem; ssl_certificate_key /tmp/parity-tls/all.pem;
    location / { proxy_pass http://127.0.0.1:8099; proxy_set_header Host $host; }
  }
}
CONF
nginx -c /tmp/bench-nginx/conf 2> /dev/null &
proxy=$!
trap 'kill $proxy' EXIT
for bot in "$@"; do
  dir=$(mktemp -d); cd "$dir"; bot=$(realpath "$bot")
  cp "$here/parity/protection_all/config.json" "$here/../../lang.yml" .
  "$bench" pid "$rounds" ${DROP:-} > result & load=$!
  sleep 0.4
  "$bot" > bot.txt 2>&1 & echo $! > pid
  wait $load
  echo "== $bot ($(stat -c %s "$bot") bytes)"
  awk 'match($0, /"times_us":\[[^]]*\]/) {
    n = split(substr($0, RSTART + 12, RLENGTH - 13), t, ","); asort(t)
    $0 = substr($0, 1, RSTART - 1) "\"p50_us\":" t[int(n / 2)] ",\"p99_us\":" t[int(n * 99 / 100)] "}" } { print }' result
  kill -TERM "$(cat pid)"; wait "$(cat pid)" || true
done
