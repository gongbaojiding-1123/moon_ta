///|
/// Detect points where `fast` crosses strictly above `slow`.
pub fn cross_over(fast : Array[Double?], slow : Array[Double?]) -> Array[Bool] {
  let n = if fast.length() < slow.length() {
    fast.length()
  } else {
    slow.length()
  }
  let out : Array[Bool] = Array::make(n, false)
  for i = 1; i < n; i = i + 1 {
    match (fast[i - 1], slow[i - 1], fast[i], slow[i]) {
      (Some(fp), Some(sp), Some(fc), Some(sc)) => out[i] = fp <= sp && fc > sc
      _ => ()
    }
  }
  out
}

///|
/// Detect points where `fast` crosses strictly below `slow`.
pub fn cross_under(fast : Array[Double?], slow : Array[Double?]) -> Array[Bool] {
  let n = if fast.length() < slow.length() {
    fast.length()
  } else {
    slow.length()
  }
  let out : Array[Bool] = Array::make(n, false)
  for i = 1; i < n; i = i + 1 {
    match (fast[i - 1], slow[i - 1], fast[i], slow[i]) {
      (Some(fp), Some(sp), Some(fc), Some(sc)) => out[i] = fp >= sp && fc < sc
      _ => ()
    }
  }
  out
}

///|
/// Generate golden-cross (`Buy`) and death-cross (`Sell`) signals from two SMAs.
pub fn sma_crossover_signals(
  prices : Array[Double],
  fast_period : Int32,
  slow_period : Int32,
) -> Array[Signal] {
  let n = prices.length()
  let signals : Array[Signal] = Array::make(n, Neutral)
  let fast = sma(prices, fast_period)
  let slow = sma(prices, slow_period)
  let up = cross_over(fast, slow)
  let down = cross_under(fast, slow)
  for i = 0; i < n; i = i + 1 {
    if up[i] {
      signals[i] = Buy
    } else if down[i] {
      signals[i] = Sell
    }
  }
  signals
}

///|
/// Evaluate an equity curve and return `(total_return, max_drawdown, sharpe_ratio)`.
/// `sharpe_ratio` uses sample std dev of bar-to-bar returns (non-annualized, rf = 0).
pub fn evaluate_equity_curve(equity : Array[Double]) -> BacktestStats {
  let n = equity.length()
  if n < 2 || equity[0] <= 0.0 {
    return {
      total_return: 0.0,
      max_drawdown: 0.0,
      sharpe_ratio: 0.0,
      win_rate: 0.0,
      profit_factor: 0.0,
      trades: 0,
    }
  }
  let total_return = (equity[n - 1] - equity[0]) / equity[0]
  let mut peak = equity[0]
  let mut max_dd = 0.0
  let rets : Array[Double] = []
  for i = 1; i < n; i = i + 1 {
    if equity[i] > peak {
      peak = equity[i]
    }
    if peak > 0.0 {
      let dd = (peak - equity[i]) / peak
      if dd > max_dd {
        max_dd = dd
      }
    }
    if equity[i - 1] > 0.0 {
      rets.push((equity[i] - equity[i - 1]) / equity[i - 1])
    }
  }
  let mut sharpe = 0.0
  let rn = rets.length()
  if rn >= 2 {
    let mut sum = 0.0
    for i = 0; i < rn; i = i + 1 {
      sum = sum + rets[i]
    }
    let mean = sum / rn.to_double()
    let mut var_sum = 0.0
    for i = 0; i < rn; i = i + 1 {
      let d = rets[i] - mean
      var_sum = var_sum + d * d
    }
    let std_dev = (var_sum / (rn - 1).to_double()).sqrt()
    if std_dev > 0.0 {
      sharpe = mean / std_dev
    }
  }
  {
    total_return,
    max_drawdown: max_dd,
    sharpe_ratio: sharpe,
    win_rate: 0.0,
    profit_factor: 0.0,
    trades: 0,
  }
}

///|
/// Backtest a long-only strategy driven by `signals` on `prices`.
/// Enters with 100% equity on `Buy`, exits on `Sell` (or marks to market at the final bar).
pub fn backtest_signals(
  prices : Array[Double],
  signals : Array[Signal],
) -> BacktestStats {
  let n = if prices.length() < signals.length() {
    prices.length()
  } else {
    signals.length()
  }
  if n == 0 || prices[0] <= 0.0 {
    return {
      total_return: 0.0,
      max_drawdown: 0.0,
      sharpe_ratio: 0.0,
      win_rate: 0.0,
      profit_factor: 0.0,
      trades: 0,
    }
  }
  let equity : Array[Double] = Array::make(n, 1.0)
  let mut cash = 1.0
  let mut shares = 0.0
  let mut entry_price = 0.0
  let mut in_pos = false
  let mut trades = 0
  let mut wins = 0
  let mut gross_win = 0.0
  let mut gross_loss = 0.0
  for i = 0; i < n; i = i + 1 {
    let price = prices[i]
    match signals[i] {
      Buy =>
        if !in_pos && price > 0.0 {
          shares = cash / price
          entry_price = price
          cash = 0.0
          in_pos = true
        }
      Sell =>
        if in_pos {
          let exit_val = shares * price
          let pnl = (price - entry_price) / entry_price
          trades = trades + 1
          if pnl > 0.0 {
            wins = wins + 1
            gross_win = gross_win + pnl
          } else if pnl < 0.0 {
            gross_loss = gross_loss - pnl
          }
          cash = exit_val
          shares = 0.0
          in_pos = false
        }
      Neutral => ()
    }
    equity[i] = if in_pos { shares * price } else { cash }
  }
  // Close open position at the final bar for win-rate/profit-factor accounting.
  if in_pos {
    let last_price = prices[n - 1]
    let pnl = (last_price - entry_price) / entry_price
    trades = trades + 1
    if pnl > 0.0 {
      wins = wins + 1
      gross_win = gross_win + pnl
    } else if pnl < 0.0 {
      gross_loss = gross_loss - pnl
    }
  }
  let curve = evaluate_equity_curve(equity)
  let win_rate = if trades == 0 {
    0.0
  } else {
    wins.to_double() / trades.to_double()
  }
  let profit_factor = if gross_loss == 0.0 {
    if gross_win > 0.0 {
      gross_win
    } else {
      0.0
    }
  } else {
    gross_win / gross_loss
  }
  {
    total_return: curve.total_return,
    max_drawdown: curve.max_drawdown,
    sharpe_ratio: curve.sharpe_ratio,
    win_rate,
    profit_factor,
    trades,
  }
}
