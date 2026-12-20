# Builds the bot as one static file and packs it with ffmpeg and yt-dlp.
#   docker build -t oreobot -f owlang/Dockerfile .
#   docker run -v "$PWD/bot:/bot" oreobot       config.json, lang.yml and data/ are in ./bot
# Only the file, for the Pterodactyl eggs:
#   docker build --target file -o . -f owlang/Dockerfile .      writes ./bot.bin
FROM alpine:3.23 AS build
RUN apk add --no-cache clang gcc g++ musl-dev linux-headers make cmake git pkgconf perl python3 maven openjdk21-jdk \
  openssl-dev openssl-libs-static zlib-static sqlite-dev sqlite-static pcre2-dev pcre2-static yaml-dev yaml-static \
  libsodium-dev libsodium-static rabbitmq-c-dev rabbitmq-c-static
# Alpine has no static version of these.
RUN set -e; \
  get() { \
    git clone -q --depth 1 -b $2 https://github.com/$1 /tmp/s; shift 2; \
    cmake -S /tmp/s -B /tmp/s/b -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
      -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_POLICY_VERSION_MINIMUM=3.5 "$@" > /dev/null; \
    make -s -C /tmp/s/b -j8 install > /dev/null; rm -rf /tmp/s; \
  }; \
  get json-c/json-c json-c-0.18-20240915 -DBUILD_TESTING=OFF -DBUILD_APPS=OFF; \
  get xiph/opus v1.5.2 -DOPUS_BUILD_PROGRAMS=OFF; \
  get curl/curl curl-8_17_0 -DBUILD_CURL_EXE=OFF -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF -DENABLE_CURL_MANUAL=OFF \
    -DBUILD_TESTING=OFF -DHTTP_ONLY=ON -DCURL_USE_LIBPSL=OFF -DCURL_USE_LIBSSH2=OFF -DUSE_NGHTTP2=OFF -DUSE_LIBIDN2=OFF \
    -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF -DCURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt -DCURL_CA_PATH=none; \
  get mongodb/mongo-c-driver 1.30.4 -DENABLE_STATIC=ON -DENABLE_SHARED=OFF -DENABLE_TESTS=OFF -DENABLE_EXAMPLES=OFF \
    -DENABLE_SASL=OFF -DENABLE_ICU=OFF -DENABLE_SNAPPY=OFF -DENABLE_ZSTD=OFF -DENABLE_CLIENT_SIDE_ENCRYPTION=OFF \
    -DENABLE_MONGODB_AWS_AUTH=OFF -DENABLE_UNINSTALL=OFF -DUSE_BUNDLED_UTF8PROC=ON
COPY owlang /src/owlang
RUN cd /src && STATIC=1 sh owlang/build.sh owlang/main.ow /out/bot.bin

FROM scratch AS file
COPY --from=build /out/bot.bin /bot.bin

FROM alpine:3.23
RUN apk add --no-cache ca-certificates tzdata ffmpeg yt-dlp && adduser -D -u 1000 oreobot
COPY --from=build /out/bot.bin /usr/local/bin/oreobot
USER oreobot
WORKDIR /bot
ENTRYPOINT ["oreobot"]
CMD ["-config", "config.json"]
