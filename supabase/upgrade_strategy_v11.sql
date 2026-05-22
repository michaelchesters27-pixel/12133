-- XAUUSD Hourly Engine V11 strategy upgrade for an EXISTING Supabase project.
-- Run this if you already ran the V10 schema. If starting fresh, run schema.sql only.

alter table public.hourly_engine_settings
  add column if not exists strategy_timeframe text not null default 'M5',
  add column if not exists bias_filter_mode text not null default 'STRICT',
  add column if not exists max_late_entry_r numeric not null default 0.4,
  add column if not exists atr_buffer_mult numeric not null default 0.15,
  add column if not exists entry_buffer_mult numeric not null default 0.05,
  add column if not exists max_stop_distance numeric not null default 8,
  add column if not exists news_protection_mode text not null default 'BLOCK_AUTO_TRADES',
  add column if not exists news_block_before_minutes integer not null default 30,
  add column if not exists news_block_after_minutes integer not null default 15,
  add column if not exists news_currency text not null default 'USD',
  add column if not exists high_impact_news_times text not null default '';

alter table public.bridge_trade_ideas
  add column if not exists order_type text not null default 'BUY_STOP',
  add column if not exists entry numeric,
  add column if not exists stop_loss numeric,
  add column if not exists take_profit numeric,
  add column if not exists expires_at timestamptz;

update public.hourly_engine_settings
set strategy_timeframe='M5',
    bias_filter_mode=coalesce(nullif(bias_filter_mode,''),'STRICT'),
    news_protection_mode=coalesce(nullif(news_protection_mode,''),'BLOCK_AUTO_TRADES')
where singleton_key='default';
