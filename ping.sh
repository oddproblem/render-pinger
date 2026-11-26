#!/usr/bin/env bash
# Pings every URL in urls.txt in parallel. Any HTTP response (even 404) counts
# as "awake" -- the point is just to send traffic so Render doesn't spin down.
set -u
cd "$(dirname "$0")"

ping_one() {
  url="$1"
  # Cold starts on Render can take ~50s, so allow a generous timeout.
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 90 "$url")
  if [ "$code" = "000" ]; then
    echo "FAIL  $url (no response)"
    return 1
  fi
  echo "OK    $url ($code)"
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
