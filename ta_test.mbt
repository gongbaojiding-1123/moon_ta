///|
fn assert_close(
  actual : Double,
  expected : Double,
  eps~ : Double = 1.0e-6,
) -> Unit raise {
  let diff = if actual >= expected {
    actual - expected
  } else {
    expected - actual
  }
  if diff > eps {
    fail("expected \{expected}, got \{actual} (diff=\{diff} > \{eps})")
  }
}

///|
fn assert_opt_close(
  actual : Double?,
  expected : Double?,
  eps~ : Double = 1.0e-6,
) -> Unit raise {
  match (actual, expected) {
    (None, None) => ()
    (Some(a), Some(e)) => assert_close(a, e, eps~)
    (None, Some(e)) => fail("expected Some(\{e}), got None")
    (Some(a), None) => fail("expected None, got Some(\{a})")
  }
}

///|
fn make_test_candles() -> Array[@moon_ta.Candle] {
  [
    @moon_ta.Candle::new(10.0, 12.0, 9.0, 11.0, 100.0),
    @moon_ta.Candle::new(11.0, 13.0, 10.0, 12.0, 150.0),
    @moon_ta.Candle::new(12.0, 12.5, 10.5, 11.0, 200.0),
    @moon_ta.Candle::new(11.0, 14.0, 11.0, 13.0, 120.0),
    @moon_ta.Candle::new(13.0, 15.0, 12.0, 14.0, 180.0),
    @moon_ta.Candle::new(14.0, 14.5, 12.5, 13.0, 90.0),
    @moon_ta.Candle::new(13.0, 16.0, 13.0, 15.5, 220.0),
    @moon_ta.Candle::new(15.5, 17.0, 15.0, 16.0, 250.0),
    @moon_ta.Candle::new(16.0, 16.5, 14.0, 14.5, 140.0),
    @moon_ta.Candle::new(14.5, 15.5, 13.5, 15.0, 160.0),
  ]
}

///|
test "sma batch and streaming equivalence" {
  let values : Array[Double] = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
  let out = @moon_ta.sma(values, 3)
  assert_opt_close(out[0], None)
  assert_opt_close(out[1], None)
  assert_opt_close(out[2], Some(2.0))
  assert_opt_close(out[3], Some(3.0))
  assert_opt_close(out[4], Some(4.0))
  assert_opt_close(out[5], Some(5.0))

  let stream = @moon_ta.SmaStream::new(3)
  for i = 0; i < values.length(); i = i + 1 {
    let s = stream.next(values[i])
    assert_opt_close(s, out[i])
  }
  assert_opt_close(stream.value(), Some(5.0))
}

///|
test "ema batch and streaming equivalence" {
  let values : Array[Double] = [10.0, 11.0, 12.0, 13.0, 14.0, 15.0]
  let out = @moon_ta.ema(values, 3)
  assert_opt_close(out[0], None)
  assert_opt_close(out[1], None)
  assert_opt_close(out[2], Some(11.0))
  // k = 2/(3+1) = 0.5 -> next = (13 - 11)*0.5 + 11 = 12
  assert_opt_close(out[3], Some(12.0))
  assert_opt_close(out[4], Some(13.0))
  assert_opt_close(out[5], Some(14.0))

  let stream = @moon_ta.EmaStream::new(3)
  for i = 0; i < values.length(); i = i + 1 {
    assert_opt_close(stream.next(values[i]), out[i])
  }
}

///|
test "wma reference values" {
  let values : Array[Double] = [1.0, 2.0, 3.0, 4.0, 5.0]
  let out = @moon_ta.wma(values, 3)
  assert_opt_close(out[0], None)
  assert_opt_close(out[1], None)
  assert_opt_close(out[2], Some(14.0 / 6.0))
  assert_opt_close(out[3], Some(20.0 / 6.0))
  assert_opt_close(out[4], Some(26.0 / 6.0))
}

///|
test "vwap calculation and zero volume" {
  let candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(10.0, 12.0, 8.0, 10.0, 0.0),
    @moon_ta.Candle::new(10.0, 12.0, 8.0, 10.0, 100.0),
    @moon_ta.Candle::new(10.0, 16.0, 14.0, 15.0, 100.0),
  ]
  let out = @moon_ta.vwap(candles)
  assert_opt_close(out[0], None)
  assert_opt_close(out[1], Some(10.0))
  assert_opt_close(out[2], Some(12.5))
}

///|
test "rsi batch, streaming, and flat/uptrend edges" {
  let values : Array[Double] = [
    44.0, 44.34, 44.09, 43.61, 44.33, 44.83, 45.10, 45.42, 45.84, 46.08,
  ]
  let out = @moon_ta.rsi(values, 4)
  assert_opt_close(out[0], None)
  assert_opt_close(out[3], None)
  let stream = @moon_ta.RsiStream::new(4)
  for i = 0; i < values.length(); i = i + 1 {
    assert_opt_close(stream.next(values[i]), out[i])
  }

  let up : Array[Double] = [1.0, 2.0, 3.0, 4.0, 5.0]
  let up_rsi = @moon_ta.rsi(up, 3)
  assert_opt_close(up_rsi[3], Some(100.0))
  assert_opt_close(up_rsi[4], Some(100.0))

  let flat : Array[Double] = [10.0, 10.0, 10.0, 10.0, 10.0]
  let flat_rsi = @moon_ta.rsi(flat, 3)
  assert_opt_close(flat_rsi[3], Some(50.0))
}

///|
test "macd produces aligned output" {
  let values : Array[Double] = [
    10.0, 11.0, 12.0, 13.0, 14.0, 13.5, 14.5, 15.0, 16.0, 15.5, 16.5, 17.0,
  ]
  let res = @moon_ta.macd(values, 3, 6, 3)
  assert_eq(res.length(), values.length())
  assert_true(res[0] is None)
  assert_true(res[6] is None)
  match res[7] {
    Some(p) => {
      assert_close(p.histogram, p.macd - p.signal)
      assert_true(p.macd > 0.0)
    }
    None => fail("expected Some(MacdPoint) at index 7")
  }
}

///|
test "stochastic, roc, cci, williams_r" {
  let candles = make_test_candles()
  let st = @moon_ta.stochastic(candles, 3, 2)
  assert_eq(st.length(), candles.length())
  match st[9] {
    Some(p) => {
      assert_true(p.k >= 0.0 && p.k <= 100.0)
      assert_true(p.d >= 0.0 && p.d <= 100.0)
    }
    None => fail("expected stochastic value at index 9")
  }

  let prices = @moon_ta.closes(candles)
  let r = @moon_ta.roc(prices, 2)
  assert_opt_close(r[0], None)
  assert_opt_close(r[1], None)
  assert_opt_close(r[2], Some(0.0))

  let c = @moon_ta.cci(candles, 5)
  assert_eq(c.length(), candles.length())
  assert_true(c[3] is None)
  assert_true(c[4] is Some(_))

  let wr = @moon_ta.williams_r(candles, 3)
  match wr[9] {
    Some(v) => assert_true(v >= -100.0 && v <= 0.0)
    None => fail("expected williams_r value at index 9")
  }
}

///|
test "atr, bollinger_bands, and keltner_channel" {
  let candles = make_test_candles()
  let tr = @moon_ta.true_range(candles)
  assert_close(tr[0], 3.0)
  assert_close(tr[1], 3.0)

  let a = @moon_ta.atr(candles, 3)
  assert_opt_close(a[0], None)
  assert_opt_close(a[1], None)
  assert_true(a[2] is Some(_))

  let flat : Array[Double] = [100.0, 100.0, 100.0, 100.0]
  let bb = @moon_ta.bollinger_bands(flat, 3, 2.0)
  match bb[2] {
    Some(b) => {
      assert_close(b.upper, 100.0)
      assert_close(b.middle, 100.0)
      assert_close(b.lower, 100.0)
      assert_close(b.bandwidth, 0.0)
      assert_close(b.percent_b, 0.5)
    }
    None => fail("expected bollinger band at index 2")
  }

  let kc = @moon_ta.keltner_channel(candles, 3, 3, 1.5)
  match kc[9] {
    Some(k) => assert_true(k.upper > k.middle && k.middle > k.lower)
    None => fail("expected keltner channel at index 9")
  }
}

///|
test "obv and mfi" {
  let candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(10.0, 10.0, 10.0, 10.0, 100.0),
    @moon_ta.Candle::new(10.0, 11.0, 10.0, 11.0, 50.0),
    @moon_ta.Candle::new(11.0, 11.0, 10.0, 10.0, 30.0),
    @moon_ta.Candle::new(10.0, 10.0, 10.0, 10.0, 70.0),
  ]
  let o = @moon_ta.obv(candles)
  assert_close(o[0], 0.0)
  assert_close(o[1], 50.0)
  assert_close(o[2], 20.0)
  assert_close(o[3], 20.0)

  let m = @moon_ta.mfi(make_test_candles(), 4)
  assert_true(m[3] is None)
  match m[9] {
    Some(v) => assert_true(v >= 0.0 && v <= 100.0)
    None => fail("expected mfi at index 9")
  }
}

///|
test "edge cases: empty and invalid periods" {
  let empty : Array[Double] = []
  assert_eq(@moon_ta.sma(empty, 3).length(), 0)
  assert_eq(@moon_ta.ema(empty, 3).length(), 0)
  assert_eq(@moon_ta.rsi(empty, 14).length(), 0)
  assert_eq(@moon_ta.bollinger_bands(empty, 20, 2.0).length(), 0)

  let vals : Array[Double] = [1.0, 2.0, 3.0]
  assert_true(@moon_ta.sma(vals, 0)[0] is None)
  assert_true(@moon_ta.sma(vals, 5)[2] is None)
  assert_true(@moon_ta.ema(vals, -1)[0] is None)
  assert_true(@moon_ta.rsi(vals, 3)[2] is None)
  assert_true(@moon_ta.SmaStream::new(0).next(1.0) is None)
  assert_true(@moon_ta.EmaStream::new(-2).next(1.0) is None)
  assert_true(@moon_ta.RsiStream::new(0).next(1.0) is None)
}

///|
test "crossover signals and backtest statistics" {
  let equity : Array[Double] = [100.0, 120.0, 90.0, 110.0]
  let stats = @moon_ta.evaluate_equity_curve(equity)
  assert_close(stats.total_return, 0.1)
  assert_close(stats.max_drawdown, 0.25)

  let prices : Array[Double] = [10.0, 10.0, 15.0, 12.0, 12.0, 18.0]
  let signals : Array[@moon_ta.Signal] = [
    @moon_ta.Neutral,
    @moon_ta.Buy,
    @moon_ta.Sell,
    @moon_ta.Buy,
    @moon_ta.Neutral,
    @moon_ta.Sell,
  ]
  let bt = @moon_ta.backtest_signals(prices, signals)
  assert_eq(bt.trades, 2)
  assert_close(bt.win_rate, 1.0)
  assert_close(bt.total_return, 1.25)
  assert_close(bt.max_drawdown, 0.0)
}
