#!/usr/bin/env bash
# Runs inside the container: unpacks the payload of the lot at its original absolute paths, checks every sha256, then runs the cases, PAR at a time.
# A case whose archive exists in /out is finished; its return code is in <id>/rc. The simulator result is never judged here.
set -euo pipefail
export HOME=/home/duytan LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive
# the archive keeps only the newest libc; the snapshot of this date has the versions of the reference machine
apt-get update -qq && apt-get install -y -qq --no-install-recommends ca-certificates > /dev/null
SNAP=20261220T000000Z; apt-get update -qq --snapshot $SNAP
apt-get install -y -qq --snapshot $SNAP --no-install-recommends zstd time --allow-downgrades $(cat /repo/apt.txt /repo/apt_pin.txt) > /dev/null || { echo "::error::APT_FAILED"; exit 3; }
( cd /usr/lib/x86_64-linux-gnu && sha256sum -c /repo/libs.sha256 ) || { echo "::error::LIBRARY_MISMATCH $(dpkg-query -W libc6 libgomp1 libstdc++6 | tr "\n\t" "  ")"; exit 4; }
mkdir -p "$HOME"; cat /repo/payload/"$LOT".tar.zst* | zstd -dc | tar -xf - -C /
D=$HOME/work_tmp/gha/$LOT
sha256sum --quiet -c "$D/goi.sha256" || { echo "::error::PAYLOAD_MISMATCH"; exit 5; }
grep -m1 "model name" /proc/cpuinfo; nproc
one() { local id=$1 t0 g=$HOME/gha_out; t0=$(date +%s); mkdir -p "$g"
  ( cd "$D" && bash mot.sh "$id" ) > "$g/$id.out" 2>&1 || true
  mkdir -p "$g/$id"; mv "$g/$id.out" "$g/$id/gha.out"
  { echo "seconds $(( $(date +%s) - t0 ))"; grep -m1 "model name" /proc/cpuinfo; } > "$g/$id/gha.txt"
  tar -C "$g" -cf - "$id" | zstd -q -9 > "/out/.$id.part" && mv "/out/.$id.part" "/out/$id.tar.zst"
  echo "::notice::$id rc $(cat "$g/$id/rc" 2>/dev/null || echo none) $(( $(date +%s) - t0 )) s"; }
for id in $IDS; do
  while [ "$(jobs -rp | wc -l)" -ge "$PAR" ]; do wait -n || true; done
  one "$id" &
done
wait
