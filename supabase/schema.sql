-- XAUUSD Hourly Engine Auto Bridge V11 STRATEGY UPGRADE CLEAN FRESH SCHEMA
-- Run this ONE file only in a BRAND NEW Supabase project.
-- Do not run old upgrade files.

create extension if not exists pgcrypto;

-- =========================================================
-- SETTINGS / ADMIN CONTROL
-- =========================================================
create table public.hourly_engine_settings (
  id uuid primary key default gen_random_uuid(),
  singleton_key text not null unique default 'default',
  symbol text not null default 'XAU/USD',
  mt5_symbol text not null default 'XAUUSD',
  scanner_enabled boolean not null default false,
  scan_start_time text not null default '08:00',
  scan_end_time text not null default '17:00',
  max_trade_ideas integer not null default 10 check (max_trade_ideas >= 0 and max_trade_ideas <= 50),
  cooling_off_minutes integer not null default 30 check (cooling_off_minutes >= 0 and cooling_off_minutes <= 240),
  min_confirmation_score integer not null default 70 check (min_confirmation_score >= 1 and min_confirmation_score <= 100),
  tp1_rr numeric not null default 1.0 check (tp1_rr >= 0.5 and tp1_rr <= 1.1),
  tp2_rr numeric not null default 1.1 check (tp2_rr > tp1_rr and tp2_rr <= 1.2),
  stop_distance numeric not null default 5 check (stop_distance >= 0.5 and stop_distance <= 50),
  pending_expiry_minutes integer not null default 240 check (pending_expiry_minutes >= 30 and pending_expiry_minutes <= 1440),
  performance_min_sample integer not null default 30 check (performance_min_sample >= 10 and performance_min_sample <= 200),
  strategy_timeframe text not null default 'M5',
  bias_filter_mode text not null default 'STRICT' check (bias_filter_mode in ('OFF','STRICT','FULL_AGREEMENT')),
  max_late_entry_r numeric not null default 0.4 check (max_late_entry_r >= 0 and max_late_entry_r <= 2),
  atr_buffer_mult numeric not null default 0.15 check (atr_buffer_mult >= 0 and atr_buffer_mult <= 1),
  entry_buffer_mult numeric not null default 0.05 check (entry_buffer_mult >= 0 and entry_buffer_mult <= 1),
  max_stop_distance numeric not null default 8 check (max_stop_distance >= 0.5 and max_stop_distance <= 50),
  news_protection_mode text not null default 'BLOCK_AUTO_TRADES' check (news_protection_mode in ('OFF','WARNING_ONLY','BLOCK_AUTO_TRADES','HARD_BLOCK')),
  news_block_before_minutes integer not null default 30 check (news_block_before_minutes >= 0 and news_block_before_minutes <= 240),
  news_block_after_minutes integer not null default 15 check (news_block_after_minutes >= 0 and news_block_after_minutes <= 240),
  news_currency text not null default 'USD',
  high_impact_news_times text not null default '',
  updated_at timestamptz not null default now()
);

insert into public.hourly_engine_settings (singleton_key)
values ('default')
on conflict (singleton_key) do nothing;

-- =========================================================
-- SCAN LOGS
-- =========================================================
create table public.hourly_engine_scans (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  app_timezone text not null default 'Europe/London',
  local_date text,
  local_time text,
  local_hour integer,
  local_minute integer,
  hour_key text,
  decision_bucket text,
  symbol text not null,
  phase text not null,
  state text not null,
  reversal_score integer not null default 0,
  continuation_score integer not null default 0,
  selected_type text,
  selected_direction text,
  reason text,
  current_price numeric,
  previous_hour_high numeric,
  previous_hour_low numeric,
  current_hour_high numeric,
  current_hour_low numeric,
  raw jsonb not null default '{}'::jsonb
);

-- =========================================================
-- HOURLY ENGINE IDEAS + OUTCOMES
-- =========================================================
create table public.hourly_engine_ideas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  app_timezone text not null default 'Europe/London',
  local_date text,
  local_time text,
  local_hour integer,
  local_minute integer,
  hour_key text not null,
  time_bucket text,
  decision_minute integer,
  decision_bucket text,
  symbol text not null,
  setup_type text not null,
  direction text not null check (direction in ('BUY','SELL')),
  score integer not null,
  status text not null default 'PENDING',
  entry numeric not null,
  stop_loss numeric not null,
  risk numeric,
  tp1 numeric not null,
  tp2 numeric not null,
  rr_tp1 numeric not null default 1.0 check (rr_tp1 >= 0.5 and rr_tp1 <= 1.1),
  rr_tp2 numeric not null default 1.1,
  reason text,
  outcome text,
  outcome_at timestamptz,
  outcome_local_time text,
  triggered_at timestamptz,
  trigger_local_time text,
  entry_hit boolean not null default false,
  tp1_hit boolean not null default false,
  tp2_hit boolean not null default false,
  sl_hit boolean not null default false,
  max_rr_reached numeric not null default 0,
  duration_minutes integer,
  candles_evaluated integer not null default 0,
  evaluation_note text,
  raw jsonb not null default '{}'::jsonb,
  unique (hour_key, symbol, setup_type, direction)
);

-- =========================================================
-- MT5 BRIDGE QUEUE
-- =========================================================
create table public.bridge_trade_ideas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  source text not null default 'HOURLY_ENGINE',
  source_idea_id uuid references public.hourly_engine_ideas(id) on delete set null,
  symbol text not null default 'XAUUSD',
  side text not null check (side in ('BUY','SELL')),
  rr numeric not null default 1.0 check (rr >= 0.5 and rr <= 1.1),
  stop_distance numeric not null default 5 check (stop_distance >= 0.5 and stop_distance <= 50),
  order_type text not null default 'BUY_STOP' check (order_type in ('BUY_STOP','SELL_STOP','MARKET')),
  entry numeric,
  stop_loss numeric,
  take_profit numeric,
  expires_at timestamptz,
  status text not null default 'PENDING',
  seen_at timestamptz,
  accepted_at timestamptz,
  executed_at timestamptz,
  rejected_at timestamptz,
  expired_at timestamptz,
  closed_at timestamptz,
  ticket text,
  position_id text,
  executed_price numeric,
  executed_lot numeric,
  profit numeric,
  error_message text,
  raw jsonb not null default '{}'::jsonb
);

-- =========================================================
-- EXECUTION / DEBUG LOGS
-- =========================================================
create table public.bridge_execution_logs (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  bridge_trade_id uuid references public.bridge_trade_ideas(id) on delete set null,
  action text not null,
  message text,
  raw jsonb not null default '{}'::jsonb
);

-- =========================================================
-- INDEXES
-- =========================================================
create index hourly_engine_scans_created_at_idx on public.hourly_engine_scans (created_at desc);
create index hourly_engine_scans_hour_key_idx on public.hourly_engine_scans (hour_key);
create index hourly_engine_ideas_created_at_idx on public.hourly_engine_ideas (created_at desc);
create index hourly_engine_ideas_status_idx on public.hourly_engine_ideas (status);
create index hourly_engine_ideas_outcome_idx on public.hourly_engine_ideas (outcome);
create index hourly_engine_ideas_hour_key_idx on public.hourly_engine_ideas (hour_key);
create index bridge_trade_ideas_created_at_idx on public.bridge_trade_ideas (created_at desc);
create index bridge_trade_ideas_status_idx on public.bridge_trade_ideas (status);
create index bridge_trade_ideas_source_idea_idx on public.bridge_trade_ideas (source_idea_id);
create index bridge_execution_logs_created_at_idx on public.bridge_execution_logs (created_at desc);

-- =========================================================
-- API ACCESS
-- This app uses Netlify functions with the Supabase service role key.
-- Public RLS is not needed for the dashboard because browser calls Netlify, not Supabase directly.
-- =========================================================

-- DONE
