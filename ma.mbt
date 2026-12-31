///|
/// Simple Moving Average (SMA).
/// Returns an array aligned with `values`, with `None` during the warmup period.
pub fn sma(values : Array[Double], period : Int32) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let mut sum = 0.0
  for i = 0; i < n; i = i + 1 {
    sum = sum + values[i]
    if i >= period {
      sum = sum - values[i - period]
    }
    if i >= period - 1 {
      out[i] = Some(sum / period.to_double())
    }
  }
  out
}

///|
/// Stateful streaming Simple Moving Average (O(1) per update).
pub struct SmaStream {
  period : Int32
  window : Array[Double]
  mut idx : Int32
  mut count : Int32
  mut sum : Double
  mut current : Double?
}

///|
/// Create a new streaming SMA calculator for the given `period`.
pub fn SmaStream::new(period : Int32) -> SmaStream {
  let safe_period = if period > 0 { period } else { 0 }
  {
    period: safe_period,
    window: Array::make(safe_period, 0.0),
    idx: 0,
    count: 0,
    sum: 0.0,
    current: None,
  }
}

///|
/// Feed the next value into the stream and return the latest SMA if warmed up.
pub fn SmaStream::next(self : SmaStream, value : Double) -> Double? {
  if self.period <= 0 {
    return None
  }
  if self.count < self.period {
    self.window[self.idx] = value
    self.sum = self.sum + value
    self.count = self.count + 1
    self.idx = (self.idx + 1) % self.period
    if self.count == self.period {
      self.current = Some(self.sum / self.period.to_double())
    }
  } else {
    let old = self.window[self.idx]
    self.window[self.idx] = value
    self.sum = self.sum - old + value
    self.idx = (self.idx + 1) % self.period
    self.current = Some(self.sum / self.period.to_double())
  }
  self.current
}

///|
/// Current SMA value without advancing state.
pub fn SmaStream::value(self : SmaStream) -> Double? {
  self.current
}

///|
/// Exponential Moving Average (EMA) seeded with the first SMA window.
/// Returns an array aligned with `values`, with `None` during warmup.
pub fn ema(values : Array[Double], period : Int32) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let k = 2.0 / (period.to_double() + 1.0)
  let mut sum = 0.0
  for i = 0; i < period; i = i + 1 {
    sum = sum + values[i]
  }
  let mut prev = sum / period.to_double()
  out[period - 1] = Some(prev)
  for i = period; i < n; i = i + 1 {
    prev = (values[i] - prev) * k + prev
    out[i] = Some(prev)
  }
  out
}

///|
/// Stateful streaming Exponential Moving Average (seeded with initial SMA).
pub struct EmaStream {
  period : Int32
  alpha : Double
  mut count : Int32
  mut sum : Double
  mut current : Double?
}

///|
/// Create a new streaming EMA calculator for the given `period`.
pub fn EmaStream::new(period : Int32) -> EmaStream {
  let safe_period = if period > 0 { period } else { 0 }
  let alpha = if safe_period > 0 {
    2.0 / (safe_period.to_double() + 1.0)
  } else {
    0.0
  }
  { period: safe_period, alpha, count: 0, sum: 0.0, current: None, }
}

///|
/// Feed the next value into the stream and return the latest EMA if warmed up.
pub fn EmaStream::next(self : EmaStream, value : Double) -> Double? {
  if self.period <= 0 {
    return None
  }
  match self.current {
    None => {
      self.sum = self.sum + value
      self.count = self.count + 1
      if self.count == self.period {
        self.current = Some(self.sum / self.period.to_double())
      }
    }
    Some(prev) => {
      let next_val = (value - prev) * self.alpha + prev
      self.current = Some(next_val)
    }
  }
  self.current
}

///|
/// Current EMA value without advancing state.
pub fn EmaStream::value(self : EmaStream) -> Double? {
  self.current
}

///|
/// Weighted Moving Average (WMA) with linearly increasing weights `1..period`.
pub fn wma(values : Array[Double], period : Int32) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || period > n {
    return out
  }
  let denom = (period * (period + 1)).to_double() / 2.0
  for i = period - 1; i < n; i = i + 1 {
    let mut weighted_sum = 0.0
    for j = 0; j < period; j = j + 1 {
      let weight = (j + 1).to_double()
      weighted_sum = weighted_sum + values[i - period + 1 + j] * weight
    }
    out[i] = Some(weighted_sum / denom)
  }
  out
}

///|
/// Cumulative Volume Weighted Average Price (VWAP).
/// Returns `None` for any bar before cumulative volume becomes positive.
pub fn vwap(candles : Array[Candle]) -> Array[Double?] {
  let n = candles.length()
  let out : Array[Double?] = Array::make(n, None)
  let mut cum_pv = 0.0
  let mut cum_vol = 0.0
  for i = 0; i < n; i = i + 1 {
    let c = candles[i]
    let vol = if c.volume > 0.0 { c.volume } else { 0.0 }
    cum_pv = cum_pv + c.typical_price() * vol
    cum_vol = cum_vol + vol
    if cum_vol > 0.0 {
      out[i] = Some(cum_pv / cum_vol)
    }
  }
  out
}
