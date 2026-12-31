///|
fn calc_rsi_from_avgs(avg_gain : Double, avg_loss : Double) -> Double {
  if avg_loss == 0.0 {
    if avg_gain == 0.0 {
      50.0
    } else {
      100.0
    }
  } else {
    let rs = avg_gain / avg_loss
    100.0 - 100.0 / (1.0 + rs)
  }
}

///|
/// Relative Strength Index (RSI) using Wilder's smoothing method.
/// Output range is `[0.0, 100.0]`. Flat series produce `50.0`; zero loss with positive gain produces `100.0`.
pub fn rsi(values : Array[Double], period : Int32) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || n <= period {
    return out
  }
  let p = period.to_double()
  let mut gain_sum = 0.0
  let mut loss_sum = 0.0
  for i = 1; i <= period; i = i + 1 {
    let diff = values[i] - values[i - 1]
    if diff > 0.0 {
      gain_sum = gain_sum + diff
    } else {
      loss_sum = loss_sum - diff
    }
  }
  let mut avg_gain = gain_sum / p
  let mut avg_loss = loss_sum / p
  out[period] = Some(calc_rsi_from_avgs(avg_gain, avg_loss))
  for i = period + 1; i < n; i = i + 1 {
    let diff = values[i] - values[i - 1]
    let gain = if diff > 0.0 { diff } else { 0.0 }
    let loss = if diff < 0.0 { -diff } else { 0.0 }
    avg_gain = (avg_gain * (p - 1.0) + gain) / p
    avg_loss = (avg_loss * (p - 1.0) + loss) / p
    out[i] = Some(calc_rsi_from_avgs(avg_gain, avg_loss))
  }
  out
}

///|
/// Stateful streaming RSI calculator using Wilder's smoothing.
pub struct RsiStream {
  period : Int32
  mut prev_value : Double?
  mut count : Int32
  mut gain_sum : Double
  mut loss_sum : Double
  mut avg_gain : Double
  mut avg_loss : Double
  mut warmed : Bool
  mut current : Double?
}

///|
/// Create a new streaming RSI calculator for the given `period`.
pub fn RsiStream::new(period : Int32) -> RsiStream {
  let safe_period = if period > 0 { period } else { 0 }
  {
    period: safe_period,
    prev_value: None,
    count: 0,
    gain_sum: 0.0,
    loss_sum: 0.0,
    avg_gain: 0.0,
    avg_loss: 0.0,
    warmed: false,
    current: None,
  }
}

///|
/// Feed the next price into the stream and return the latest RSI if warmed up.
pub fn RsiStream::next(self : RsiStream, value : Double) -> Double? {
  if self.period <= 0 {
    return None
  }
  match self.prev_value {
    None => {
      self.prev_value = Some(value)
      return None
    }
    Some(prev) => {
      let diff = value - prev
      self.prev_value = Some(value)
      let gain = if diff > 0.0 { diff } else { 0.0 }
      let loss = if diff < 0.0 { -diff } else { 0.0 }
      let p = self.period.to_double()
      if !self.warmed {
        self.gain_sum = self.gain_sum + gain
        self.loss_sum = self.loss_sum + loss
        self.count = self.count + 1
        if self.count == self.period {
          self.avg_gain = self.gain_sum / p
          self.avg_loss = self.loss_sum / p
          self.warmed = true
          self.current = Some(calc_rsi_from_avgs(self.avg_gain, self.avg_loss))
        }
      } else {
        self.avg_gain = (self.avg_gain * (p - 1.0) + gain) / p
        self.avg_loss = (self.avg_loss * (p - 1.0) + loss) / p
        self.current = Some(calc_rsi_from_avgs(self.avg_gain, self.avg_loss))
      }
      self.current
    }
  }
}

///|
/// Current RSI value without advancing state.
pub fn RsiStream::value(self : RsiStream) -> Double? {
  self.current
}

///|
/// Moving Average Convergence Divergence (MACD).
/// Computes `macd = ema(fast) - ema(slow)`, `signal = ema(macd, signal_period)`,
/// and `histogram = macd - signal`.
pub fn macd(
  values : Array[Double],
  fast_period : Int32,
  slow_period : Int32,
  signal_period : Int32,
) -> Array[MacdPoint?] {
  let n = values.length()
  let out : Array[MacdPoint?] = Array::make(n, None)
  if fast_period <= 0 || slow_period <= 0 || signal_period <= 0 || n == 0 {
    return out
  }
  let fast = ema(values, fast_period)
  let slow = ema(values, slow_period)
  let macd_vals : Array[Double] = []
  let macd_indices : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    match (fast[i], slow[i]) {
      (Some(f), Some(s)) => {
        macd_vals.push(f - s)
        macd_indices.push(i)
      }
      _ => ()
    }
  }
  let sig = ema(macd_vals, signal_period)
  for j = 0; j < macd_vals.length(); j = j + 1 {
    match sig[j] {
      Some(s_val) => {
        let m_val = macd_vals[j]
        out[macd_indices[j]] = Some({
          macd: m_val,
          signal: s_val,
          histogram: m_val - s_val,
        })
      }
      None => ()
    }
  }
  out
}

///|
/// Stochastic Oscillator (%K and %D).
pub fn stochastic(
  candles : Array[Candle],
  k_period : Int32,
  d_period : Int32,
) -> Array[StochPoint?] {
  let n = candles.length()
  let out : Array[StochPoint?] = Array::make(n, None)
  if k_period <= 0 || d_period <= 0 || k_period > n {
    return out
  }
  let k_vals : Array[Double] = []
  let k_indices : Array[Int32] = []
  for i = k_period - 1; i < n; i = i + 1 {
    let mut hi = candles[i].high
    let mut lo = candles[i].low
    for j = i - k_period + 1; j < i; j = j + 1 {
      hi = max_d(hi, candles[j].high)
      lo = min_d(lo, candles[j].low)
    }
    let span = hi - lo
    let k = if span == 0.0 {
      50.0
    } else {
      (candles[i].close - lo) / span * 100.0
    }
    k_vals.push(k)
    k_indices.push(i)
  }
  let d_vals = sma(k_vals, d_period)
  for j = 0; j < k_vals.length(); j = j + 1 {
    match d_vals[j] {
      Some(d) => out[k_indices[j]] = Some({ k: k_vals[j], d, })
      None => ()
    }
  }
  out
}

///|
/// Rate of Change (ROC) expressed in percent: `((p_t - p_{t-period}) / p_{t-period}) * 100`.
pub fn roc(values : Array[Double], period : Int32) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period >= n {
    return out
  }
  for i = period; i < n; i = i + 1 {
    let prev = values[i - period]
    if prev != 0.0 {
      out[i] = Some((values[i] - prev) / prev * 100.0)
    }
  }
  out
}

///|
/// Commodity Channel Index (CCI) using Lambert's constant `0.015`.
pub fn cci(candles : Array[Candle], period : Int32) -> Array[Double?] {
  let n = candles.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let tps = candles.map(fn(c) { c.typical_price() })
  let tp_sma = sma(tps, period)
  for i = period - 1; i < n; i = i + 1 {
    match tp_sma[i] {
      Some(mean_tp) => {
        let mut dev_sum = 0.0
        for j = i - period + 1; j <= i; j = j + 1 {
          dev_sum = dev_sum + abs_d(tps[j] - mean_tp)
        }
        let mean_dev = dev_sum / period.to_double()
        if mean_dev == 0.0 {
          out[i] = Some(0.0)
        } else {
          out[i] = Some((tps[i] - mean_tp) / (0.015 * mean_dev))
        }
      }
      None => ()
    }
  }
  out
}

///|
/// Williams %R oscillator, range `[-100.0, 0.0]`.
pub fn williams_r(candles : Array[Candle], period : Int32) -> Array[Double?] {
  let n = candles.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  for i = period - 1; i < n; i = i + 1 {
    let mut hi = candles[i].high
    let mut lo = candles[i].low
    for j = i - period + 1; j < i; j = j + 1 {
      hi = max_d(hi, candles[j].high)
      lo = min_d(lo, candles[j].low)
    }
    let span = hi - lo
    if span == 0.0 {
      out[i] = Some(-50.0)
    } else {
      out[i] = Some((hi - candles[i].close) / span * -100.0)
    }
  }
  out
}
