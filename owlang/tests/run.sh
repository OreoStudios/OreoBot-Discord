#!/bin/bash
# Plays the scenarios in parity/ against the bot and compares with what the
# original Go bot did. Run as root in a throwaway container: it points the API
# hosts at a local mock through /etc/hosts and a self-signed certificate.
#   run.sh <oreobot> <parity tool> [scenario ...]
#   PART=2/3 run.sh ...           plays the second third of the scenarios
#   RECORD=<Go bot> run.sh ...    records expected/ again with the Go bot
set -u
bot=$(realpath "$1"); tool=$(realpath "$2"); shift 2
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-/tmp/parity-work}; mkdir -p "$work"
hosts="discord.com cdn.discordapp.com media.discordapp.net raw.githubusercontent.com api.github.com api.ocr.space api.stripe.com api-m.paypal.com api-m.sandbox.paypal.com api.coinbase.com api.commerce.coinbase.com api.mojang.com voice.parity.test"

tls=/tmp/parity-tls
if [ ! -f $tls/all.pem ]; then
  mkdir -p $tls
  openssl req -x509 -newkey rsa:2048 -nodes -keyout $tls/ca.key -out $tls/ca.crt -days 30 -subj /CN=parity-test 2> /dev/null
  openssl req -newkey rsa:2048 -nodes -keyout $tls/key -out $tls/csr -subj /CN=parity-test 2> /dev/null
  names=$(for h in $hosts; do printf 'DNS:%s,' "$h"; done)
  openssl x509 -req -in $tls/csr -CA $tls/ca.crt -CAkey $tls/ca.key -CAcreateserial -days 30 -out $tls/crt -extfile <(echo "subjectAltName=${names%,}") 2> /dev/null
  cat $tls/crt $tls/key > $tls/all.pem
  cp $tls/ca.crt /usr/local/share/ca-certificates/parity-test.crt
  update-ca-certificates > /dev/null 2>&1
  for h in $hosts; do echo "127.0.0.1 $h" >> /etc/hosts; done
fi
socat OPENSSL-LISTEN:443,cert=$tls/all.pem,verify=0,fork,reuseaddr TCP:127.0.0.1:8099 2> /dev/null &
proxy=$!
trap 'kill $proxy' EXIT
# ffmpeg's result depends on the processor's features; without them it is the same everywhere.
if command -v ffmpeg > /dev/null; then
  mkdir -p /tmp/parity-bin
  printf '#!/bin/sh\nexec %s -cpuflags 0 "$@"\n' "$(command -v ffmpeg)" > /tmp/parity-bin/ffmpeg
  chmod +x /tmp/parity-bin/ffmpeg
  export PATH=/tmp/parity-bin:$PATH
fi
# Debian's libmongoc is not built for ThreadSanitizer, so its own locks look like races.
export TSAN_OPTIONS=ignore_noninstrumented_modules=1
sleep 0.3

# play <program> <scenario directory> <result directory>
play() {
  rm -rf "$3"; mkdir -p "$3/run"
  [ ! -f "$2/setup.sh" ] || bash "$2/setup.sh" > "$3/setup.txt" 2>&1 || { cat "$3/setup.txt"; return 1; }
  cp "$2/config.json" "$here/../../lang.yml" "$3/run/"
  [ -d "$2/files" ] && cp -r "$2/files/." "$3/run/"
  cd "$3/run" || exit 2
  for script in "$2"/script*.txt; do # script2.txt runs after a restart
    local known=()
    [ -n "${RECORD:-}" ] || known=("$2/expected/log" "$(cat "$3/log" 2> /dev/null | grep -c '^STEP ')")
    "$tool" record "$script" "$3/part.log" "${known[@]}" > "$3/mock.txt" 2>&1 & local mock=$!
    sleep 0.4
    "$1" >> "$3/bot.txt" 2>&1 & local pid=$!; echo $pid > bot.pid
    wait $mock || { echo "the script could not be played"; cat "$3/mock.txt"; return 1; }
    kill -TERM $pid 2> /dev/null; wait $pid; local code=$?
    [ $code = 0 ] || [ -n "${RECORD:-}" ] || { echo "the bot ended with $code"; return 1; }
    cat "$3/part.log" >> "$3/log"
  done
  ! grep -q 'Sanitizer\|runtime error:' "$3/bot.txt"
}

all=$(ls "$here/parity")
[ -z "${PART:-}" ] || all=$(echo "$all" | awk "NR % ${PART#*/} == ${PART%/*} % ${PART#*/}")
failed=0
for name in ${*:-$all}; do
  scenario=$here/parity/$name; out=$work/$name
  if [ -n "${RECORD:-}" ]; then
    play "$(realpath "$RECORD")" "$scenario" "$out" || failed=1
    rm -rf "$scenario/expected"; mkdir -p "$scenario/expected"
    cp "$out/log" "$scenario/expected/"; [ -d "$out/run/data" ] && cp -r "$out/run/data" "$scenario/expected/"
    echo "recorded $name"; continue
  fi
  if ! play "$bot" "$scenario" "$out"; then
    failed=1; echo "FAILED  $name"; tail -n 60 "$out/bot.txt"; continue
  fi
  "$tool" compare "$scenario/expected/log" "$out/log" > "$out/diff.txt"
  [ ! -d "$scenario/expected/data" ] || "$tool" data "$scenario/expected/data" "$out/run/data" >> "$out/diff.txt"
  # Deliberate changes are listed in the scenario, word for word; anything else fails.
  grep -v '^steps \|^data differences ' "$out/diff.txt" > "$out/found.txt"
  [ -z "${ACCEPT:-}" ] || { rm -f "$scenario/deliberate.txt"; [ ! -s "$out/found.txt" ] || cp "$out/found.txt" "$scenario/deliberate.txt"; }
  allowed=$scenario/deliberate.txt; [ -f "$allowed" ] || allowed=/dev/null
  if diff "$allowed" "$out/found.txt" > "$out/unexpected.txt"; then
    echo "ok      $name: $(tail -n 2 "$out/diff.txt" | tr '\n' ' ')$([ $allowed = /dev/null ] || echo '(all deliberate)')"
  else
    failed=1; echo "FAILED  $name"; cut -c 1-1500 "$out/unexpected.txt"; tail -n 60 "$out/bot.txt"
  fi
done
exit $failed
