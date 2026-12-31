///|
/// Adapter utilities allowing `moon_ta` to consume precomputed indicator series
/// directly from external MoonBit TA libraries (such as `yiii0012/moontalib`)
/// without rewriting indicator math.

///|
/// Generate crossover `Buy` / `Sell` signals from two aligned `Double?` series
/// computed by any external indicator library.
pub fn signals_from_external_series(
  fast : Array[Double?],
  slow : Array[Double?],
) -> Array[Signal] {
  let n = if fast.length() < slow.length() {
    fast.length()
  } else {
    slow.length()
  }
  let signals : Array[Signal] = Array::make(n, Neutral)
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
/// Convert a dense `Array[Double]` (where `NaN` marks warmup entries, as used by
/// some TA-Lib-style libraries) into an aligned `Array[Double?]`.
pub fn dense_to_optional(values : Array[Double]) -> Array[Double?] {
  let n = values.length()
  let out : Array[Double?] = Array::make(n, None)
  for i = 0; i < n; i = i + 1 {
    let v = values[i]
    if v == v {
      out[i] = Some(v)
    }
  }
  out
}

///|
/// Generate crossover signals directly from dense `Array[Double]` outputs
/// (treating `NaN` values as warmup points).
pub fn signals_from_dense_series(
  fast : Array[Double],
  slow : Array[Double],
) -> Array[Signal] {
  signals_from_external_series(dense_to_optional(fast), dense_to_optional(slow))
}

///|
/// Generate mean-reversion signals from any external oscillator series
/// (e.g., RSI, CCI, MFI, Williams %R from an external TA library).
pub fn threshold_signals(
  series : Array[Double?],
  buy_below : Double,
  sell_above : Double,
) -> Array[Signal] {
  let n = series.length()
  let signals : Array[Signal] = Array::make(n, Neutral)
  for i = 0; i < n; i = i + 1 {
    match series[i] {
      Some(v) =>
        if v <= buy_below {
          signals[i] = Buy
        } else if v >= sell_above {
          signals[i] = Sell
        }
      None => ()
    }
  }
  signals
}
