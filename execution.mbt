///|
/// Realistic event-driven execution engine supporting commissions, slippage,
/// stop-loss / take-profit exits, fractional sizing, and A-share T+1 constraints.
#derive(Eq, Debug)
pub(all) struct ExecutionConfig {
  commission_bps : Double
  slippage_bps : Double
  stop_loss_pct : Double
  take_profit_pct : Double
  t_plus_one : Bool
  position_fraction : Double
}

///|
/// Default realistic retail execution configuration (5 bps fee, 5 bps slippage,
/// 5% stop-loss, 12% take-profit, T+1 enabled, 100% position sizing).
pub fn ExecutionConfig::default() -> ExecutionConfig {
  {
    commission_bps: 5.0,
    slippage_bps: 5.0,
    stop_loss_pct: 0.05,
    take_profit_pct: 0.12,
    t_plus_one: true,
    position_fraction: 1.0,
  }
}

///|
/// Record of a single closed trade produced by `run_execution`.
#derive(Eq, Debug)
pub(all) struct TradeRecord {
  entry_bar : Int32
  exit_bar : Int32
  entry_price : Double
  exit_price : Double
  net_return : Double
  holding_bars : Int32
  exit_reason : String
}

///|
/// Full output of an event-driven backtest execution.
#derive(Eq, Debug)
pub(all) struct ExecutionResult {
  equity_curve : Array[Double]
  trades : Array[TradeRecord]
  total_fees : Double
}

///|
fn clamp_fraction(x : Double) -> Double {
  if x < 0.0 {
    0.0
  } else if x > 1.0 {
    1.0
  } else {
    x
  }
}

///|
/// Execute `signals` on `candles` with commissions, slippage, stop-loss,
/// take-profit, and optional T+1 holding constraint.
pub fn run_execution(
  candles : Array[Candle],
  signals : Array[Signal],
  config : ExecutionConfig,
) -> ExecutionResult {
  let n = if candles.length() < signals.length() {
    candles.length()
  } else {
    signals.length()
  }
  if n == 0 {
    return { equity_curve: [], trades: [], total_fees: 0.0, }
  }
  let fee_rate = max_d(0.0, config.commission_bps) / 10000.0
  let slip_rate = max_d(0.0, config.slippage_bps) / 10000.0
  let pos_frac = clamp_fraction(config.position_fraction)

  let equity_curve : Array[Double] = Array::make(n, 1.0)
  let trades : Array[TradeRecord] = []

  let mut cash = 1.0
  let mut shares = 0.0
  let mut in_pos = false
  let mut entry_bar = 0
  let mut entry_fill = 0.0
  let mut entry_cost = 0.0
  let mut total_fees = 0.0

  for i = 0; i < n; i = i + 1 {
    let close = candles[i].close
    let sig = signals[i]

    if in_pos {
      let can_sell = if config.t_plus_one { i > entry_bar } else { true }
      if can_sell && close > 0.0 {
        let raw_ret = (close - entry_fill) / entry_fill
        let hit_sl = config.stop_loss_pct > 0.0 &&
          raw_ret <= -config.stop_loss_pct
        let hit_tp = config.take_profit_pct > 0.0 &&
          raw_ret >= config.take_profit_pct
        let hit_sig = sig is Sell
        if hit_sl || hit_tp || hit_sig {
          let exit_fill = close * (1.0 - slip_rate)
          let gross_proceeds = shares * exit_fill
          let exit_fee = gross_proceeds * fee_rate
          let net_proceeds = gross_proceeds - exit_fee
          total_fees = total_fees + exit_fee
          cash = cash + net_proceeds
          let net_ret = if entry_cost > 0.0 {
            (net_proceeds - entry_cost) / entry_cost
          } else {
            0.0
          }
          let reason = if hit_sl {
            "STOP_LOSS"
          } else if hit_tp {
            "TAKE_PROFIT"
          } else {
            "SIGNAL"
          }
          trades.push({
            entry_bar,
            exit_bar: i,
            entry_price: entry_fill,
            exit_price: exit_fill,
            net_return: net_ret,
            holding_bars: i - entry_bar,
            exit_reason: reason,
          })
          shares = 0.0
          in_pos = false
        }
      }
    } else if sig is Buy && close > 0.0 && pos_frac > 0.0 {
      let budget = cash * pos_frac
      let entry_fee = budget * fee_rate
      let invest = budget - entry_fee
      if invest > 0.0 {
        entry_fill = close * (1.0 + slip_rate)
        shares = invest / entry_fill
        cash = cash - budget
        entry_bar = i
        entry_cost = budget
        total_fees = total_fees + entry_fee
        in_pos = true
      }
    }

    equity_curve[i] = if in_pos { cash + shares * close } else { cash }
  }

  // Mark open position to market at the final bar so trade statistics stay complete.
  if in_pos {
    let last_idx = n - 1
    let last_close = candles[last_idx].close
    let exit_fill = last_close * (1.0 - slip_rate)
    let gross_proceeds = shares * exit_fill
    let exit_fee = gross_proceeds * fee_rate
    let net_proceeds = gross_proceeds - exit_fee
    let net_ret = if entry_cost > 0.0 {
      (net_proceeds - entry_cost) / entry_cost
    } else {
      0.0
    }
    trades.push({
      entry_bar,
      exit_bar: last_idx,
      entry_price: entry_fill,
      exit_price: exit_fill,
      net_return: net_ret,
      holding_bars: last_idx - entry_bar,
      exit_reason: "EOD",
    })
  }

  { equity_curve, trades, total_fees, }
}
