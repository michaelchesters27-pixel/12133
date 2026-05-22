# XAUUSD Hourly Engine V11 - Strategy Upgrade

This is a deploy-ready upgrade of the XAUUSD Hourly Engine / MT5 Bridge.

## What changed in V11

- Final trade idea confirmation moved from M3 to **M5**.
- M3 is still used as a pressure / early-warning layer only.
- H1 remains the previous-hour reference and session-bias layer.
- H4 bias is generated from H1 candles and used as the higher-timeframe filter.
- Bias gate added:
  - `STRICT` default: H1 must agree; H4 must not strongly oppose.
  - `FULL_AGREEMENT`: H1 and H4 must both agree.
  - `OFF`: ignore bias.
- Previous day, Asian session and London session liquidity levels are considered.
- Structure-based stop loss with ATR-style buffer.
- Late-entry / chase filter.
- Maximum structure-stop size filter.
- Optional news protection modes:
  - `OFF`
  - `WARNING_ONLY`
  - `BLOCK_AUTO_TRADES`
  - `HARD_BLOCK`
- MT5 bridge now receives scanner-defined pending stop order details:
  - Entry
  - Stop loss
  - TP1
  - Order type: BUY_STOP or SELL_STOP

## Supabase

For a brand new Supabase project, run:

```sql
supabase/schema.sql
```

For an existing V10 Supabase project, run:

```sql
supabase/upgrade_strategy_v11.sql
```

## Netlify environment variables

Keep the same variables as before:

```text
SUPABASE_URL
SUPABASE_SERVICE_ROLE_KEY
TWELVEDATA_API_KEY
APP_TIMEZONE=Europe/London
BRIDGE_API_TOKEN=020921
DEFAULT_SYMBOL=XAU/USD
```

## Important MT5 note

Use the updated EA file:

```text
mt5/SemiAutoBridgeEA.mq5
```

The old EA placed market trades from broker live price. The V11 EA is designed to place pending stop orders using the scanner's own Entry, Stop Loss and TP.

## News protection

News protection is controlled from the dashboard. It uses manual high-impact UK-time entries, one per line, for example:

```text
2026-05-22 13:30
2026-05-24 19:00
```

Default mode is `BLOCK_AUTO_TRADES`, which allows scans and logging but blocks the MT5 bridge during the protected news window.
