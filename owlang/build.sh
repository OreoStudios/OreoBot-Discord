#!/bin/sh
# Builds a native program from OWLang sources.
#   owlang/build.sh                          the bot, optimised: owlang/out/oreobot
#   SAN=address,undefined owlang/build.sh    with sanitizers (or SAN=thread)
#   owlang/build.sh owlang/tests/parity.ow /tmp/parity    another program
# Needs a JDK and Maven (compiler only), clang, pkg-config and the libraries in
# owlang/packages.txt. The compiler version comes from dependencies.lock.yml;
# OWLANG=<checkout> uses that checkout instead.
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
[ -f "$jar" ] || mvn -q -B -ntp -f "$OWLANG/pom.xml" -DskipTests package

java -jar "$jar" deps install "$here" > /dev/null
java -jar "$jar" llvm "$main" "$out.ll" > /dev/null

native=$OWLANG/native-system
if [ -n "$SAN" ]; then
  flags="-g -O1 -fno-omit-frame-pointer -fsanitize=$SAN"
else
  flags="-O2 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -fPIE -pie -Wl,-z,relro,-z,now -Wl,--as-needed -s"
fi
clang -std=gnu11 -Wall -Wextra -Wno-override-module $flags -ffile-prefix-map="$OWLANG"=. \
  "$out.ll" "$native"/ow_runtime.c "$native"/ow_runtime_data.c "$native"/ow_runtime_net.c "$native"/ow_system*.c \
  $(pkg-config --cflags --libs yaml-0.1 libcurl openssl sqlite3 json-c libpcre2-8) -lm -lpthread -o "$out"
rm "$out.ll"
