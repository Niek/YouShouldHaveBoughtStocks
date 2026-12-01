#!/bin/bash

# Google Finance redirects clients without a browser user agent to /finance/unsupported
ua='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/142.0.0.0 Safari/537.36'
tickers=$(grep "ticker: " content/_index.md | cut -d" " -f6)

for t in $tickers; do
  exchange=${t%%:*}
  symbol=${t#*:}
  # The quote page embeds its data as JSON: ["MSFT","NASDAQ"],"Microsoft Corp",0,"USD",[487.2,...
  price=$(curl -s -L -A "$ua" "https://www.google.com/finance/quote/${symbol}:${exchange}" \
    | grep -Eo "\[\"${symbol}\",\"${exchange}\"\],\"[^\"]*\",[0-9]+,\"[A-Z]+\",\[[0-9.]+" \
    | head -1 | grep -Eo '[0-9.]+$')
  if ! [[ "$price" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then echo "Got wrong price '${price}' for ticker ${t}, exiting..."; exit 1; fi
  line=$(($(grep -n "${t}" content/_index.md |  cut -d: -f1) + 3))
  echo "Ticker ${t} is currently \$${price}"
  if [[ "$OSTYPE" == "darwin"* ]]; then
    sed -i '' "${line}s/.*/    currentprice: ${price}/" content/_index.md
  else
    sed -i "${line}s/.*/    currentprice: ${price}/" content/_index.md
  fi
done
