///|
/// True Range (TR) for each candle.
/// For the first bar, TR is `high - low`.
pub fn true_range(candles : Array[Candle]) -> Array[Double] {
  let n = candles.length()
  let out : Array[Double] = Array::make(n, 0.0)
  if n == 0 {
    return out
  }
  out[0] = candles[0].high - candles[0].low
  for i = 1; i < n; i = i + 1 {
    let c = candles[i]
    let prev_close = candles[i - 1].close
    let hl = c.high - c.low
    let hc = abs_d(c.high - prev_close)
    let lc = abs_d(c.low - prev_close)
    out[i] = max_d(hl, max_d(hc, lc))
  }
  out
}

///|
/// Average True Range (ATR) using Wilder's smoothing.
pub fn atr(candles : Array[Candle], period : Int32) -> Array[Double?] {
  let n = candles.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let tr = true_range(candles)
  let p = period.to_double()
  let mut sum = 0.0
  for i = 0; i < period; i = i + 1 {
    sum = sum + tr[i]
  }
  let mut prev = sum / p
  out[period - 1] = Some(prev)
  for i = period; i < n; i = i + 1 {
    prev = (prev * (p - 1.0) + tr[i]) / p
    out[i] = Some(prev)
  }
  out
}

///|
/// Bollinger Bands using population standard deviation over `period`.
/// Also computes `bandwidth = (upper - lower) / middle` and `percent_b`.
pub fn bollinger_bands(
  values : Array[Double],
  period : Int32,
  std_dev_mult : Double,
) -> Array[BandPoint?] {
  let n = values.length()
  let out : Array[BandPoint?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let mid_arr = sma(values, period)
  let p = period.to_double()
  for i = period - 1; i < n; i = i + 1 {
    match mid_arr[i] {
      Some(mid) => {
        let mut var_sum = 0.0
        for j = i - period + 1; j <= i; j = j + 1 {
          let d = values[j] - mid
          var_sum = var_sum + d * d
        }
        let std_dev = (var_sum / p).sqrt()
        let upper = mid + std_dev_mult * std_dev
        let lower = mid - std_dev_mult * std_dev
        let band_span = upper - lower
        let bandwidth = if mid == 0.0 { 0.0 } else { band_span / mid }
        let percent_b = if band_span == 0.0 {
          0.5
        } else {
          (values[i] - lower) / band_span
        }
        out[i] = Some({ upper, middle: mid, lower, bandwidth, percent_b, })
      }
      None => ()
    }
  }
  out
}

///|
/// Keltner Channel: `middle = EMA(close, ema_period)`, `upper/lower = middle +/- mult * ATR(atr_period)`.
pub fn keltner_channel(
  candles : Array[Candle],
  ema_period : Int32,
  atr_period : Int32,
  mult : Double,
) -> Array[BandPoint?] {
  let n = candles.length()
  let out : Array[BandPoint?] = Array::make(n, None)
  if ema_period <= 0 || atr_period <= 0 || n == 0 {
    return out
  }
  let mid_arr = ema(closes(candles), ema_period)
  let atr_arr = atr(candles, atr_period)
  for i = 0; i < n; i = i + 1 {
    match (mid_arr[i], atr_arr[i]) {
      (Some(mid), Some(a)) => {
        let upper = mid + mult * a
        let lower = mid - mult * a
        let span = upper - lower
        let bandwidth = if mid == 0.0 { 0.0 } else { span / mid }
        let percent_b = if span == 0.0 {
          0.5
        } else {
          (candles[i].close - lower) / span
        }
        out[i] = Some({ upper, middle: mid, lower, bandwidth, percent_b, })
      }
      _ => ()
    }
  }
  out
}
