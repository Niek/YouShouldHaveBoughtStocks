# YouShouldHaveBoughtStocks.com

This is the source code of YouShouldHaveBoughtStocks.com

```bash
# Development:
hugo serve
# Production build
hugo --minify
```

GitHub Actions runs `./update-data.sh` hourly using the `TICKER_USERNAME` and
`TICKER_PASSWORD` repository secrets. To refresh prices locally, set the same
environment variables before running the script. If any quote fails after
three attempts, the script leaves `content/_index.md` unchanged.
