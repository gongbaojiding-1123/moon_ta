///|
/// Portfolio risk analytics and position-sizing utilities built on top of `ExecutionResult`.
#derive(Eq, Debug)
pub struct RiskReport {
  total_return : Double
  sharpe_ratio : Double
  sortino_ratio : Double
  calmar_ratio : Double
  max_drawdown : Double
  max_dd_duration : Int32
  win_rate : Double
  profit_factor : Double
  expectancy : Double
  max_consecutive_losses : Int32
  total_trades : Int32
  total_fees : Double
}

///|
/// Analyze an `ExecutionResult` and produce a comprehensive `RiskReport`.
pub fn analyze_execution(result : ExecutionResult) -> RiskReport {
  let eq = result.equity_curve
  let n = eq.length()
  let mut total_return = 0.0
  let mut max_dd = 0.0
  let mut max_dd_dur = 0
  let mut curr_dd_dur = 0
  let rets : Array[Double] = []

  if n >= 2 && eq[0] > 0.0 {
    total_return = (eq[n - 1] - eq[0]) / eq[0]
    let mut peak = eq[0]
    for i = 1; i < n; i = i + 1 {
      if eq[i] >= peak {
        peak = eq[i]
        curr_dd_dur = 0
      } else {
        curr_dd_dur = curr_dd_dur + 1
        if curr_dd_dur > max_dd_dur {
          max_dd_dur = curr_dd_dur
        }
        if peak > 0.0 {
          let dd = (peak - eq[i]) / peak
          if dd > max_dd {
            max_dd = dd
          }
        }
      }
      if eq[i - 1] > 0.0 {
        rets.push((eq[i] - eq[i - 1]) / eq[i - 1])
      }
    }
  }

  let mut sharpe = 0.0
  let mut sortino = 0.0
  let rn = rets.length()
  if rn >= 2 {
    let mut sum = 0.0
    let mut down_sq = 0.0
    for i = 0; i < rn; i = i + 1 {
      let r = rets[i]
      sum = sum + r
      if r < 0.0 {
        down_sq = down_sq + r * r
      }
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
    let down_dev = (down_sq / rn.to_double()).sqrt()
    if down_dev > 0.0 {
      sortino = mean / down_dev
    }
  }

  let calmar = if max_dd > 0.0 { total_return / max_dd } else { 0.0 }

  let trades = result.trades
  let tn = trades.length()
  let mut wins = 0
  let mut gross_win = 0.0
  let mut gross_loss = 0.0
  let mut sum_ret = 0.0
  let mut curr_losses = 0
  let mut max_consec_losses = 0

  for i = 0; i < tn; i = i + 1 {
    let r = trades[i].net_return
    sum_ret = sum_ret + r
    if r > 0.0 {
      wins = wins + 1
      gross_win = gross_win + r
      curr_losses = 0
    } else if r < 0.0 {
      gross_loss = gross_loss - r
      curr_losses = curr_losses + 1
      if curr_losses > max_consec_losses {
        max_consec_losses = curr_losses
      }
    } else {
      curr_losses = 0
    }
  }

  let win_rate = if tn > 0 { wins.to_double() / tn.to_double() } else { 0.0 }
  let profit_factor = if gross_loss > 0.0 {
    gross_win / gross_loss
  } else {
    gross_win
  }
  let expectancy = if tn > 0 { sum_ret / tn.to_double() } else { 0.0 }

  {
    total_return,
    sharpe_ratio: sharpe,
    sortino_ratio: sortino,
    calmar_ratio: calmar,
    max_drawdown: max_dd,
    max_dd_duration: max_dd_dur,
    win_rate,
    profit_factor,
    expectancy,
    max_consecutive_losses: max_consec_losses,
    total_trades: tn,
    total_fees: result.total_fees,
  }
}

///|
/// Fractional Kelly position sizing clamped to `[0.0, max_cap]`.
pub fn kelly_fraction(
  win_rate : Double,
  avg_win : Double,
  avg_loss : Double,
  max_cap : Double,
) -> Double {
  if win_rate <= 0.0 || win_rate >= 1.0 || avg_win <= 0.0 || avg_loss <= 0.0 {
    return 0.0
  }
  let payoff = avg_win / avg_loss
  let f = win_rate - (1.0 - win_rate) / payoff
  if f <= 0.0 {
    0.0
  } else if f > max_cap {
    max_cap
  } else {
    f
  }
}

///|
/// ATR-based volatility targeting position size clamped to `[0.0, max_cap]`.
pub fn volatility_target_size(
  current_atr : Double,
  price : Double,
  target_vol : Double,
  max_cap : Double,
) -> Double {
  if current_atr <= 0.0 || price <= 0.0 || target_vol <= 0.0 || max_cap <= 0.0 {
    return 0.0
  }
  let asset_vol = current_atr / price
  if asset_vol <= 0.0 {
    return 0.0
  }
  let raw = target_vol / asset_vol
  if raw > max_cap {
    max_cap
  } else {
    raw
  }
}
