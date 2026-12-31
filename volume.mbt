///|
/// On-Balance Volume (OBV).
pub fn obv(candles : Array[Candle]) -> Array[Double] {
  let n = candles.length()
  let out : Array[Double] = Array::make(n, 0.0)
  if n == 0 {
    return out
  }
  let mut acc = 0.0
  out[0] = 0.0
  for i = 1; i < n; i = i + 1 {
    let curr = candles[i].close
    let prev = candles[i - 1].close
    if curr > prev {
      acc = acc + candles[i].volume
    } else if curr < prev {
      acc = acc - candles[i].volume
    }
    out[i] = acc
  }
  out
}

///|
/// Money Flow Index (MFI), range `[0.0, 100.0]`.
pub fn mfi(candles : Array[Candle], period : Int32) -> Array[Double?] {
  let n = candles.length()
  let out : Array[Double?] = Array::make(n, None)
  if period <= 0 || n <= period {
    return out
  }
  let tps = candles.map(fn(c) { c.typical_price() })
  let pos_mf : Array[Double] = Array::make(n, 0.0)
  let neg_mf : Array[Double] = Array::make(n, 0.0)
  for i = 1; i < n; i = i + 1 {
    let raw_mf = tps[i] * max_d(candles[i].volume, 0.0)
    if tps[i] > tps[i - 1] {
      pos_mf[i] = raw_mf
    } else if tps[i] < tps[i - 1] {
      neg_mf[i] = raw_mf
    }
  }
  for i = period; i < n; i = i + 1 {
    let mut pos_sum = 0.0
    let mut neg_sum = 0.0
    for j = i - period + 1; j <= i; j = j + 1 {
      pos_sum = pos_sum + pos_mf[j]
      neg_sum = neg_sum + neg_mf[j]
    }
    if neg_sum == 0.0 {
      if pos_sum == 0.0 {
        out[i] = Some(50.0)
      } else {
        out[i] = Some(100.0)
      }
    } else {
      let ratio = pos_sum / neg_sum
      out[i] = Some(100.0 - 100.0 / (1.0 + ratio))
    }
  }
  out
}
