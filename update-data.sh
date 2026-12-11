#!/bin/bash

# Google Finance redirects clients without a browser user agent to /finance/unsupported
ua='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/142.0.0.0 Safari/537.36'
data_file=content/_index.md
tickers=$(grep "ticker: " "$data_file" | cut -d" " -f6)
edits=()

fetch_price() {
  local ticker=$1
  local exchange=${ticker%%:*}
  local symbol=${ticker#*:}
  local price_pattern quote price attempt
  # The quote page embeds its data as JSON: ["MSFT","NASDAQ"],"Microsoft Corp",0,"USD",[487.2,...
  price_pattern="\[\"${symbol}\",\"${exchange}\"\],\"[^\"]*\",[0-9]+,\"[A-Z]+\",\[([0-9]+(\.[0-9]+)?)(,|\])"

  for attempt in 1 2 3; do
    if quote=$(curl -fsSL --max-time 15 -A "$ua" "https://www.google.com/finance/quote/${symbol}:${exchange}") \
      && [[ "$quote" =~ $price_pattern ]]; then
      price=${BASH_REMATCH[1]}
      if [[ "$price" =~ [1-9] ]]; then
        printf '%s\n' "$price"
        return 0
      fi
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
