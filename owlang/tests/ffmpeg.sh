#!/bin/bash
# Stands in front of ffmpeg in the parity tests: runs it as asked and remembers
# every encoding. "ffmpeg reference" encodes the same again and prints the
# SHA-256 of the Opus packets, in order. What ffmpeg makes depends on the
# processor, so a checksum recorded on another machine would not do.
real=$(PATH=${PATH#/tmp/parity-bin:} command -v ffmpeg); seen=/tmp/parity-encoded; mkdir -p $seen
if [ "${1:-}" = reference ]; then
  for run in $(ls $seen); do
    # Without -reconnect_at_eof, which waits seven seconds for more.
    mapfile -d '' args < <(sed -z '/^-reconnect_at_eof$/,+1d' "$seen/$run")
    "$real" "${args[@]}" < /dev/null | "$real" -loglevel error -i pipe:0 -map 0:a -c copy -f data pipe:1
    rm "$seen/$run"
  done 2> /dev/null | sha256sum | cut -d' ' -f1
  exit
fi
# "ffmpeg filters": the filters of every encoding, and whether it began later in the song.
if [ "${1:-}" = filters ]; then
  for run in $(ls $seen); do
    mapfile -d '' args < "$seen/$run"; from=start; filter=
    for i in "${!args[@]}"; do case "${args[$i]}" in -ss) from=later;; -af) filter=${args[$i+1]};; esac; done
    echo "$from $filter"; rm "${seen:?}/${run:?}"
  done | uniq
  exit
fi
case " $* " in *" pipe:1 ") printf '%s\0' "$@" > "$seen/$(date +%s%N)";; esac
exec "$real" "$@"
