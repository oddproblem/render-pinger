#!/usr/bin/env bash
# Pings every URL in urls.txt in parallel. Any HTTP response (even 404) counts
# as "awake" -- the point is just to send traffic so Render doesn't spin down.
# A sleeping Render service can take 60s+ to boot, so a URL that times out is
# tried once more before it counts as a failure.
set -u
cd "$(dirname "$0")"

ping_one() {
  url="$1"
  for attempt in 1 2; do
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 100 "$url")
    if [ "$code" != "000" ]; then
      echo "OK    $url ($code, attempt $attempt)"
      return 0
    fi
  done
  echo "FAIL  $url (no response after 2 tries)"
  return 1
}

pids=()
while IFS= read -r line; do
  line="${line%%#*}"; line="$(echo "$line" | xargs)"
  [ -z "$line" ] && continue
  ping_one "$line" &
  pids+=($!)
done < urls.txt

fail=0
for p in "${pids[@]}"; do wait "$p" || fail=1; done
exit $fail
