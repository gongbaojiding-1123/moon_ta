///|
/// Specification for a single strategy run inside a multi-strategy benchmark.
#derive(Eq, Debug)
pub(all) struct StrategySpec {
  name : String
  signals : Array[Signal]
  config : ExecutionConfig
}

///|
/// Summary row returned by `compare_strategies`, ranked by Sharpe ratio.
#derive(Eq, Debug)
pub(all) struct StrategyBenchmarkRow {
  name : String
  report : RiskReport
  final_equity : Double
}

///|
/// Buy-and-hold baseline signal sequence: `[Buy, Neutral, ..., Neutral]`.
pub fn buy_and_hold_signals(len : Int32) -> Array[Signal] {
  if len <= 0 {
    return []
  }
  let out : Array[Signal] = Array::make(len, Signal::Neutral)
  out[0] = Signal::Buy
  out
}

///|
/// Pure price-channel Donchian breakout signals.
/// Emits `Buy` when close breaks above the prior `entry_period` high,
/// and `Sell` when close breaks below the prior `exit_period` low.
pub fn donchian_breakout_signals(
  candles : Array[Candle],
  entry_period : Int32,
  exit_period : Int32,
) -> Array[Signal] {
  let n = candles.length()
  let out : Array[Signal] = Array::make(n, Signal::Neutral)
  if n == 0 || entry_period <= 0 || exit_period <= 0 {
    return out
  }
  for i = 0; i < n; i = i + 1 {
    let can_enter = i >= entry_period
    let can_exit = i >= exit_period
    let mut is_buy = false
    if can_enter {
      let mut highest = candles[i - entry_period].high
      for j = i - entry_period + 1; j < i; j = j + 1 {
        if candles[j].high > highest {
          highest = candles[j].high
        }
      }
      if candles[i].close > highest {
        is_buy = true
      }
    }
    if is_buy {
      out[i] = Signal::Buy
    } else if can_exit {
      let mut lowest = candles[i - exit_period].low
      for j = i - exit_period + 1; j < i; j = j + 1 {
        if candles[j].low < lowest {
          lowest = candles[j].low
        }
      }
      if candles[i].close < lowest {
        out[i] = Signal::Sell
      }
    }
  }
  out
}

///|
/// Execute multiple strategy specifications under the same market bars
/// and return rows sorted descending by Sharpe ratio (tie-break: total return).
pub fn compare_strategies(
  candles : Array[Candle],
  specs : Array[StrategySpec],
) -> Array[StrategyBenchmarkRow] {
  let rows : Array[StrategyBenchmarkRow] = []
  for i = 0; i < specs.length(); i = i + 1 {
    let spec = specs[i]
    let exec_res = run_execution(candles, spec.signals, spec.config)
    let report = analyze_execution(exec_res)
    let eq_len = exec_res.equity_curve.length()
    let final_equity = if eq_len > 0 {
      exec_res.equity_curve[eq_len - 1]
    } else {
      1.0
    }
    rows.push({ name: spec.name, report, final_equity })
  }
  // Simple deterministic insertion sort (descending by sharpe_ratio, then total_return)
  for i = 1; i < rows.length(); i = i + 1 {
    let key = rows[i]
    let mut j = i - 1
    while j >= 0 {
      let cur = rows[j]
      let should_swap = key.report.sharpe_ratio > cur.report.sharpe_ratio ||
        (
          key.report.sharpe_ratio == cur.report.sharpe_ratio &&
          key.report.total_return > cur.report.total_return
        )
      if should_swap {
        rows[j + 1] = cur
        j = j - 1
      } else {
        break
      }
    }
    rows[j + 1] = key
  }
  rows
}
