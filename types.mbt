///|
/// OHLCV candlestick bar representing a single trading interval.
#derive(Eq, Debug)
pub struct Candle {
  open : Double
  high : Double
  low : Double
  close : Double
  volume : Double
}

///|
/// Create a new `Candle`.
pub fn Candle::new(
  open : Double,
  high : Double,
  low : Double,
  close : Double,
  volume : Double,
) -> Candle {
  { open, high, low, close, volume, }
}

///|
/// Typical price: `(high + low + close) / 3`.
pub fn Candle::typical_price(self : Candle) -> Double {
  (self.high + self.low + self.close) / 3.0
}

///|
/// Trading signal produced by crossover or rule-based strategies.
#derive(Eq, Debug)
pub(all) enum Signal {
  Buy
  Sell
  Neutral
}

///|
/// Single point of a price channel such as Bollinger Bands or Keltner Channel.
#derive(Eq, Debug)
pub struct BandPoint {
  upper : Double
  middle : Double
  lower : Double
  bandwidth : Double
  percent_b : Double
}

///|
/// Single point of the MACD indicator.
#derive(Eq, Debug)
pub struct MacdPoint {
  macd : Double
  signal : Double
  histogram : Double
}

///|
/// Single point of the Stochastic Oscillator (%K and %D).
#derive(Eq, Debug)
pub struct StochPoint {
  k : Double
  d : Double
}

///|
/// Summary statistics produced by backtesting or equity curve evaluation.
#derive(Eq, Debug)
pub struct BacktestStats {
  total_return : Double
  max_drawdown : Double
  sharpe_ratio : Double
  win_rate : Double
  profit_factor : Double
  trades : Int32
}

///|
/// Extract closing prices from a slice of candles.
pub fn closes(candles : Array[Candle]) -> Array[Double] {
  candles.map(fn(c) { c.close })
}

///|
/// Extract high prices from a slice of candles.
pub fn highs(candles : Array[Candle]) -> Array[Double] {
  candles.map(fn(c) { c.high })
}

///|
/// Extract low prices from a slice of candles.
pub fn lows(candles : Array[Candle]) -> Array[Double] {
  candles.map(fn(c) { c.low })
}

///|
/// Extract volumes from a slice of candles.
pub fn volumes(candles : Array[Candle]) -> Array[Double] {
  candles.map(fn(c) { c.volume })
}

///|
fn abs_d(x : Double) -> Double {
  if x < 0.0 {
    -x
  } else {
    x
  }
}

///|
fn max_d(a : Double, b : Double) -> Double {
  if a >= b {
    a
  } else {
    b
  }
}

///|
fn min_d(a : Double, b : Double) -> Double {
  if a <= b {
    a
  } else {
    b
  }
}
