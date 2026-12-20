#!/bin/bash
# Options, exit codes and shutdown of the bot: cli.sh <oreobot> <parity tool>
# Needs the proxy and host names of run.sh: run it in the same container, after.
set -u
bot=$(realpath "$1"); tool=$(realpath "$2"); here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d); cd "$work" || exit 2
failed=0
check() { if [ "$2" = "$3" ]; then echo "ok      $1"; else echo "FAILED  $1: expected $3, got $2"; tail -n 20 out.txt; failed=1; fi; }
code() { "$@" > out.txt 2>&1; echo $?; }

check "no config file" "$(code "$bot")" 1
check "unknown option" "$(code "$bot" -nope)" 2
check "-restart without a number" "$(code "$bot" -restart soon)" 2
echo '{' > bad.json;                                        check "broken config" "$(code "$bot" -config bad.json)" 1
echo '{"discord":{"token":""}}' > empty.json;                check "no token" "$(code "$bot" --config=empty.json)" 1

socat OPENSSL-LISTEN:443,cert=/tmp/parity-tls/all.pem,verify=0,fork,reuseaddr TCP:127.0.0.1:8099 2> /dev/null &
proxy=$!
cp "$here/parity/lifecycle/config.json" "$here/../../lang.yml" .
echo 'wait 200' > short.txt
"$tool" record short.txt log.txt > /dev/null 2>&1 & mock=$!
sleep 0.4
"$bot" -cleanup > out.txt 2>&1 & pid=$!
wait $mock
start=$(date +%s); kill -TERM $pid; wait $pid
check "stops on SIGTERM" $? 0
check "stops within 5 seconds" $(($(date +%s) - start < 6)) 1
check "registered its commands" "$(grep -c 'PUT /applications/100/guilds/[0-9]*/commands' log.txt)" 1

echo 'wait 63000' > long.txt
"$tool" record long.txt log.txt > /dev/null 2>&1 & mock=$!
sleep 0.4
check "scheduled restart" "$(code "$bot" -restart 1 -cleanup)" 2
wait $mock
check "-cleanup removes the commands" "$(grep -c 'commands","body":"\[\]"' log.txt)" 1
kill $proxy; rm -rf "$work"
exit $failed
