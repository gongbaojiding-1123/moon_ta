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
fn fmt_opt(v : Double?) -> String {
  match v {
    Some(x) => round2(x)
    None => "N/A"
  }
}

///|
fn sample_candles() -> Array[@ta.Candle] {
  let raw_closes : Array[Double] = [
    100.0, 101.2, 100.5, 99.8, 99.1, 98.4, 97.9, 98.6, 99.4, 100.2, 101.5, 102.8,
    104.1, 103.5, 105.0, 106.4, 107.2, 106.1, 105.4, 104.8, 105.9, 107.3, 108.8,
    110.2, 109.6, 108.5, 107.4, 106.2, 105.5, 106.8, 108.0, 109.5, 111.0, 112.4,
    113.2, 112.0, 113.8, 115.1, 114.6, 116.0,
  ]
  let out : Array[@ta.Candle] = []
  for i = 0; i < raw_closes.length(); i = i + 1 {
    let close = raw_closes[i]
    let open = if i == 0 { close - 0.5 } else { raw_closes[i - 1] }
    let base_hi = if open >= close { open } else { close }
    let base_lo = if open <= close { open } else { close }
    let high = base_hi + 0.9
    let low = base_lo - 0.8
    let volume = 1000.0 + (i % 7).to_double() * 250.0
    out.push(@ta.Candle::new(open, high, low, close, volume))
  }
  out
}

///|
fn main {
  let candles = sample_candles()
  let prices = @ta.closes(candles)
  let last = prices.length() - 1

  let sma5 = @ta.sma(prices, 5)
  let sma15 = @ta.sma(prices, 15)
  let ema12 = @ta.ema(prices, 12)
  let rsi14 = @ta.rsi(prices, 14)
  let macd_res = @ta.macd(prices, 12, 26, 9)
  let bb_res = @ta.bollinger_bands(prices, 20, 2.0)
  let atr14 = @ta.atr(candles, 14)
  let obv_res = @ta.obv(candles)
  let mfi14 = @ta.mfi(candles, 14)
  let vwap_res = @ta.vwap(candles)

  let signals = @ta.sma_crossover_signals(prices, 5, 15)
  let stats = @ta.backtest_signals(prices, signals)

  println("=== moon_ta Demo Report (40 OHLCV Bars) ===")
  println("Latest Close   : \{round2(prices[last])}")
  println("SMA(5)         : \{fmt_opt(sma5[last])}")
  println("SMA(15)        : \{fmt_opt(sma15[last])}")
  println("EMA(12)        : \{fmt_opt(ema12[last])}")
  println("VWAP           : \{fmt_opt(vwap_res[last])}")
  println("RSI(14)        : \{fmt_opt(rsi14[last])}")
  println("ATR(14)        : \{fmt_opt(atr14[last])}")
  println("MFI(14)        : \{fmt_opt(mfi14[last])}")
  println("OBV            : \{round2(obv_res[last])}")

  match macd_res[last] {
    Some(m) =>
      println(
        "MACD(12,26,9)  : macd=\{round2(m.macd)} signal=\{round2(m.signal)} hist=\{round2(m.histogram)}",
      )
    None => println("MACD(12,26,9)  : N/A")
  }

  match bb_res[last] {
    Some(b) =>
      println(
        "BOLL(20,2.0)   : upper=\{round2(b.upper)} mid=\{round2(b.middle)} lower=\{round2(b.lower)} bw=\{round4(b.bandwidth)}",
      )
    None => println("BOLL(20,2.0)   : N/A")
  }

  println("--- SMA(5)/SMA(15) Crossover Signals ---")
  for i = 0; i < signals.length(); i = i + 1 {
    match signals[i] {
      @ta.Buy => println("  Bar #\{i}: BUY  @ \{round2(prices[i])}")
      @ta.Sell => println("  Bar #\{i}: SELL @ \{round2(prices[i])}")
      @ta.Neutral => ()
    }
  }

  println("--- Backtest Summary ---")
  println("Total Return   : \{round2(stats.total_return * 100.0)}%")
  println("Max Drawdown   : \{round2(stats.max_drawdown * 100.0)}%")
  println("Sharpe Ratio   : \{round4(stats.sharpe_ratio)}")
  println("Win Rate       : \{round2(stats.win_rate * 100.0)}%")
  println("Profit Factor  : \{round4(stats.profit_factor)}")
  println("Trades         : \{stats.trades}")
}
