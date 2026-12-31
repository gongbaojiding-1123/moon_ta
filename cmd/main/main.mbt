///|
fn round2(x : Double) -> String {
  let scaled = (x * 100.0).round() / 100.0
  "\{scaled}"
}

///|
fn round4(x : Double) -> String {
  let scaled = (x * 10000.0).round() / 10000.0
  "\{scaled}"
}

///|
fn sample_candles(count : Int32) -> Array[@ta.Candle] {
  let out : Array[@ta.Candle] = []
  for i = 0; i < count; i = i + 1 {
    let cycle = (i % 14).to_double()
    let wave = if i % 14 < 7 { cycle * 0.9 } else { (14.0 - cycle) * 0.9 }
    let close = 100.0 + i.to_double() * 0.22 + wave
    let open = if i == 0 { close - 0.4 } else { out[i - 1].close }
    let hi = if open >= close { open + 0.9 } else { close + 0.9 }
    let lo = if open <= close { open - 0.8 } else { close - 0.8 }
    let vol = 1000.0 + (i % 7).to_double() * 250.0
    out.push(@ta.Candle::new(open, hi, lo, close, vol))
  }
  out
}

///|
fn main {
  let candles = sample_candles(64)
  let prices = @ta.closes(candles)

  // Case 1: Reuse external indicator arrays via adapter -> realistic execution -> risk report
  let ext_fast = @ta.sma(prices, 4)
  let ext_slow = @ta.sma(prices, 10)
  let signals = @ta.signals_from_external_series(ext_fast, ext_slow)
  let cfg = @ta.ExecutionConfig::default()
  let exec_res = @ta.run_execution(candles, signals, cfg)
  let report = @ta.analyze_execution(exec_res)

  println(
    "=== Case 1: External Indicator Adapter -> Event-Driven Execution ===",
  )
  println(
    "Bars           : \{candles.length()} | T+1=\{cfg.t_plus_one} | Fee=\{cfg.commission_bps}bps | Slip=\{cfg.slippage_bps}bps",
  )
  println("Total Return   : \{round2(report.total_return * 100.0)}%")
  println(
    "Sharpe /Sortino: \{round4(report.sharpe_ratio)} / \{round4(report.sortino_ratio)}",
  )
  println(
    "Calmar / MaxDD : \{round4(report.calmar_ratio)} / \{round2(report.max_drawdown * 100.0)}% (dur=\{report.max_dd_duration} bars)",
  )
  println(
    "WinRate / PF   : \{round2(report.win_rate * 100.0)}% / \{round4(report.profit_factor)}",
  )
  println(
    "Trades / Fees  : \{report.total_trades} / \{round4(report.total_fees)}",
  )
  println("Max Consec Loss: \{report.max_consecutive_losses}")

  // Case 2: Walk-Forward out-of-sample rolling validation
  let wf = @ta.walk_forward_sma(candles, [2, 3, 4], [6, 9, 12], 28, 12, cfg)
  println("=== Case 2: Walk-Forward Out-of-Sample Validation ===")
  for i = 0; i < wf.folds.length(); i = i + 1 {
    let f = wf.folds[i]
    println(
      "  Fold #\{f.fold_index}: best=(\{f.best_fast},\{f.best_slow}) train=\{round2(f.train_return * 100.0)}% test=\{round2(f.test_return * 100.0)}% testDD=\{round2(f.test_max_dd * 100.0)}%",
    )
  }
  println(
    "Avg Train / Test: \{round2(wf.avg_train_return * 100.0)}% / \{round2(wf.avg_test_return * 100.0)}% | Win Folds: \{wf.out_of_sample_win_folds}/\{wf.folds.length()}",
  )

  // Position sizing examples
  let k = @ta.kelly_fraction(0.55, 0.08, 0.04, 0.50)
  let vt = @ta.volatility_target_size(
    2.5,
    prices[prices.length() - 1],
    0.015,
    0.80,
  )
  println(
    "Position Sizing : Kelly(0.55, 2:1)=\{round2(k * 100.0)}% | VolTarget=\{round2(vt * 100.0)}%",
  )
}
