///|
/// Walk-Forward out-of-sample rolling parameter validation to guard against overfitting.
#derive(Eq, Debug)
pub struct WalkForwardFold {
  fold_index : Int32
  best_fast : Int32
  best_slow : Int32
  train_return : Double
  test_return : Double
  test_max_dd : Double
}

///|
/// Aggregated Walk-Forward validation summary across all rolling folds.
#derive(Eq, Debug)
pub struct WalkForwardReport {
  folds : Array[WalkForwardFold]
  avg_train_return : Double
  avg_test_return : Double
  out_of_sample_win_folds : Int32
}

///|
fn slice_candles(
  candles : Array[Candle],
  start : Int32,
  end_excl : Int32,
) -> Array[Candle] {
  let out : Array[Candle] = []
  for i = start; i < end_excl; i = i + 1 {
    out.push(candles[i])
  }
  out
}

///|
/// Run rolling Walk-Forward validation for SMA crossover parameter grids.
/// Each fold selects the best `(fast, slow)` on `[start, start + train_bars)`
/// by Sharpe ratio, then evaluates untouched out-of-sample `[start + train_bars, start + train_bars + test_bars)`.
pub fn walk_forward_sma(
  candles : Array[Candle],
  fast_candidates : Array[Int32],
  slow_candidates : Array[Int32],
  train_bars : Int32,
  test_bars : Int32,
  config : ExecutionConfig,
) -> WalkForwardReport {
  let n = candles.length()
  let folds : Array[WalkForwardFold] = []
  if train_bars <= 2 || test_bars <= 2 || train_bars + test_bars > n {
    return {
      folds,
      avg_train_return: 0.0,
      avg_test_return: 0.0,
      out_of_sample_win_folds: 0,
    }
  }

  let mut start = 0
  let mut fold_idx = 0
  let mut sum_train = 0.0
  let mut sum_test = 0.0
  let mut win_folds = 0

  while start + train_bars + test_bars <= n {
    let train_slice = slice_candles(candles, start, start + train_bars)
    let test_slice = slice_candles(
      candles,
      start + train_bars,
      start + train_bars + test_bars,
    )
    let train_closes = closes(train_slice)

    let mut best_fast = if fast_candidates.length() > 0 {
      fast_candidates[0]
    } else {
      3
    }
    let mut best_slow = if slow_candidates.length() > 0 {
      slow_candidates[0]
    } else {
      8
    }
    let mut best_score = -1.0e9
    let mut best_train_ret = 0.0

    for fi = 0; fi < fast_candidates.length(); fi = fi + 1 {
      let fp = fast_candidates[fi]
      for si = 0; si < slow_candidates.length(); si = si + 1 {
        let sp = slow_candidates[si]
        if fp > 0 && sp > fp && sp < train_bars {
          let sigs = sma_crossover_signals(train_closes, fp, sp)
          let res = run_execution(train_slice, sigs, config)
          let report = analyze_execution(res)
          let score = report.sharpe_ratio
          if score > best_score {
            best_score = score
            best_fast = fp
            best_slow = sp
            best_train_ret = report.total_return
          }
        }
      }
    }

    let test_sigs = sma_crossover_signals(
      closes(test_slice),
      best_fast,
      best_slow,
    )
    let test_res = run_execution(test_slice, test_sigs, config)
    let test_report = analyze_execution(test_res)

    folds.push({
      fold_index: fold_idx,
      best_fast,
      best_slow,
      train_return: best_train_ret,
      test_return: test_report.total_return,
      test_max_dd: test_report.max_drawdown,
    })

    sum_train = sum_train + best_train_ret
    sum_test = sum_test + test_report.total_return
    if test_report.total_return >= 0.0 {
      win_folds = win_folds + 1
    }

    start = start + test_bars
    fold_idx = fold_idx + 1
  }

  let fn_cnt = folds.length()
  let avg_train = if fn_cnt > 0 { sum_train / fn_cnt.to_double() } else { 0.0 }
  let avg_test = if fn_cnt > 0 { sum_test / fn_cnt.to_double() } else { 0.0 }

  {
    folds,
    avg_train_return: avg_train,
    avg_test_return: avg_test,
    out_of_sample_win_folds: win_folds,
  }
}
