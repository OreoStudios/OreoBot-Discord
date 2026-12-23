#!/bin/sh
# Builds a native program from OWLang sources.
#   owlang/build.sh                          the bot, optimised: owlang/out/oreobot
#   SAN=address,undefined owlang/build.sh    with sanitizers (or SAN=thread)
#   STATIC=1 owlang/build.sh                 one file that runs on any Linux (see Dockerfile)
#   owlang/build.sh owlang/tests/parity.ow /tmp/parity    another program
#   owlang/build.sh compiler                 only the compiler
# Needs a JDK and Maven (compiler only), clang, pkg-config and the libraries in
# owlang/packages.txt. The compiler version comes from dependencies.lock.yml;
# OWLANG=<checkout> uses that checkout instead, and OWCORD=<checkout> a local OWCord.
set -e
here=$(cd "$(dirname "$0")" && pwd)
main=${1:-$here/main.ow}
out=${2:-$here/out/oreobot}
mkdir -p "$(dirname "$out")"

if [ -z "$OWLANG" ]; then
  commit=$(sed -n '/name: "owsystem"/,$s/.*commit: "\(.*\)"/\1/p' "$here/dependencies.lock.yml" | head -1)
  OWLANG=$here/.ow/ow-lang-$commit
  if [ ! -d "$OWLANG" ]; then
    git init -q "$OWLANG"
    git -C "$OWLANG" fetch -q --depth 1 https://github.com/OW-Programing-Language/ow-lang "$commit"
    git -C "$OWLANG" checkout -q FETCH_HEAD
  fi
fi
jar=$OWLANG/target/OwIDE.jar
# Maven Central is sometimes unreachable or refuses requests for a while (429).
for wait in 30 60 120 240 0; do
  [ -f "$jar" ] && break
  mvn -q -B -U -ntp -f "$OWLANG/pom.xml" -DskipTests package && break
  [ $wait = 0 ] && exit 1
  echo "Building the compiler failed, trying again in $wait seconds" >&2
  sleep $wait
done
[ "$1" = compiler ] && exit 0

java -jar "$jar" deps install "$here" > /dev/null
if [ -n "$OWCORD" ]; then # a local OWCord instead of the pinned one
  rm -rf "$here/.ow/deps/owcord/native"; cp -r "$OWCORD/native" "$here/.ow/deps/owcord/"
fi
if [ -d "$OWLANG/native-system" ]; then cp "$OWLANG"/native-system/*.ow "$here/.ow/deps/owsystem/native-system/"; fi
java -jar "$jar" llvm "$main" "$out.ll" > /dev/null

native=$OWLANG/native-system
if [ -n "$SAN" ]; then
  flags="-g -O1 -fno-omit-frame-pointer -fsanitize=$SAN"
else
  flags="-O2 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -fPIE -pie -Wl,-z,relro,-z,now -Wl,--as-needed -s"
fi
mongoc=libmongoc-1.0; static=""
if [ -n "$STATIC" ]; then mongoc=libmongoc-static-1.0; static=--static; flags="$flags -static-pie"; fi
# Optional runtime parts: only what the program uses.
parts=""; libs="yaml-0.1 libcurl openssl sqlite3 json-c libpcre2-8"
if grep -q '@ow_rt_amqp_' "$out.ll"; then parts="$parts $native/ow_runtime_amqp.c"; libs="$libs librabbitmq"; fi
if grep -q '@ow_rt_mongo_' "$out.ll"; then parts="$parts $native/ow_runtime_mongo.c"; libs="$libs $mongoc"; fi
if grep -q '@ow_rt_voice_' "$out.ll"; then parts="$parts $native/ow_runtime_voice.c"; libs="$libs libsodium"; fi
if grep -q '@ow_rt_voice_peer_' "$out.ll"; then parts="$parts $native/ow_runtime_voice_peer.c"; fi # tests only
clang -std=gnu11 -Wall -Wextra -Wno-override-module $flags -ffile-prefix-map="$OWLANG"=. \
  "$out.ll" "$native"/ow_runtime.c "$native"/ow_runtime_data.c "$native"/ow_runtime_net.c "$native"/ow_system*.c $parts \
  $(pkg-config $static --cflags --libs $libs) -lm -lpthread -o "$out"
rm "$out.ll"
