#!/bin/bash

: "${TICKER_USERNAME:?TICKER_USERNAME is required}"
: "${TICKER_PASSWORD:?TICKER_PASSWORD is required}"

data_file=content/_index.md
tickers=$(grep "ticker: " "$data_file" | cut -d" " -f6)
edits=()

fetch_price() {
  local ticker=$1
  local stock="${ticker%%:*}: ${ticker#*:}"
  local price attempt

  for attempt in 1 2 3; do
    if price=$(curl -fsS --max-time 15 -u "$TICKER_USERNAME:$TICKER_PASSWORD" \
      -G --data-urlencode "stock=$stock" 'https://nivadema.com/ticker.php') \
      && [[ "$price" =~ ^[0-9]+(\.[0-9]+)?$ && "$price" =~ [1-9] ]]; then
      printf '%s\n' "$price"
      return 0
    fi
    echo "No valid price for ${ticker} (attempt ${attempt}/3)." >&2
    if [[ "$attempt" -lt 3 ]]; then sleep 2; fi
  done
  return 1
}

for t in $tickers; do
  price=$(fetch_price "$t") || exit 1
  line=$(($(grep -nF "ticker: ${t}" "$data_file" | cut -d: -f1) + 3))
  echo "Ticker ${t} is currently \$${price}"
  edits+=(-e "${line}s/.*/    currentprice: ${price}/")
done

# Keep the previous snapshot if any ticker fails.
if [[ ${#edits[@]} -eq 0 ]]; then exit 0; fi
if [[ "$OSTYPE" == "darwin"* ]]; then
  sed -i '' "${edits[@]}" "$data_file"
else
  sed -i "${edits[@]}" "$data_file"
fi
