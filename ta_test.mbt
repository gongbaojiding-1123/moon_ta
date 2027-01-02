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

///|
test "adapter converts external dense and optional series to signals" {
  let nan = 0.0 / 0.0
  let ext_fast : Array[Double] = [nan, 10.0, 10.0, 12.0, 9.0]
  let ext_slow : Array[Double] = [nan, 10.5, 10.0, 11.0, 10.0]
  let sigs = @moon_ta.signals_from_dense_series(ext_fast, ext_slow)
  assert_eq(sigs.length(), 5)
  assert_true(sigs[3] is @moon_ta.Buy)
  assert_true(sigs[4] is @moon_ta.Sell)

  let osc : Array[Double?] = [None, Some(25.0), Some(50.0), Some(78.0)]
  let osc_sigs = @moon_ta.threshold_signals(osc, 30.0, 70.0)
  assert_true(osc_sigs[0] is @moon_ta.Neutral)
  assert_true(osc_sigs[1] is @moon_ta.Buy)
  assert_true(osc_sigs[3] is @moon_ta.Sell)
}

///|
test "execution engine applies commissions and slippage" {
  let candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(100.0, 101.0, 99.0, 100.0, 1000.0),
    @moon_ta.Candle::new(100.0, 111.0, 99.0, 110.0, 1000.0),
    @moon_ta.Candle::new(110.0, 112.0, 109.0, 110.0, 1000.0),
  ]
  let signals : Array[@moon_ta.Signal] = [
    @moon_ta.Buy,
    @moon_ta.Sell,
    @moon_ta.Neutral,
  ]
  let zero_cfg : @moon_ta.ExecutionConfig = {
    commission_bps: 0.0,
    slippage_bps: 0.0,
    stop_loss_pct: 0.0,
    take_profit_pct: 0.0,
    t_plus_one: true,
    position_fraction: 1.0,
  }
  let cost_cfg : @moon_ta.ExecutionConfig = {
    commission_bps: 10.0,
    slippage_bps: 10.0,
    stop_loss_pct: 0.0,
    take_profit_pct: 0.0,
    t_plus_one: true,
    position_fraction: 1.0,
  }
  let r0 = @moon_ta.run_execution(candles, signals, zero_cfg)
  let r1 = @moon_ta.run_execution(candles, signals, cost_cfg)
  assert_close(r0.equity_curve[2], 1.1)
  assert_true(r1.equity_curve[2] < r0.equity_curve[2])
  assert_true(r1.total_fees > 0.0)
}

///|
test "execution engine stop-loss, take-profit, and T+1 exit reasons" {
  let candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(100.0, 100.0, 100.0, 100.0, 1000.0),
    @moon_ta.Candle::new(100.0, 100.0, 93.0, 94.0, 1000.0),
    @moon_ta.Candle::new(94.0, 96.0, 94.0, 95.0, 1000.0),
  ]
  let signals : Array[@moon_ta.Signal] = [
    @moon_ta.Buy,
    @moon_ta.Neutral,
    @moon_ta.Neutral,
  ]
  let sl_cfg : @moon_ta.ExecutionConfig = {
    commission_bps: 0.0,
    slippage_bps: 0.0,
    stop_loss_pct: 0.05,
    take_profit_pct: 0.15,
    t_plus_one: true,
    position_fraction: 1.0,
  }
  let sl_res = @moon_ta.run_execution(candles, signals, sl_cfg)
  assert_eq(sl_res.trades.length(), 1)
  assert_eq(sl_res.trades[0].exit_reason, "STOP_LOSS")
  assert_eq(sl_res.trades[0].exit_bar, 1)

  let tp_candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(100.0, 100.0, 100.0, 100.0, 1000.0),
    @moon_ta.Candle::new(100.0, 114.0, 100.0, 112.0, 1000.0),
  ]
  let tp_res = @moon_ta.run_execution(
    tp_candles,
    [@moon_ta.Buy, @moon_ta.Neutral],
    {
      commission_bps: 0.0,
      slippage_bps: 0.0,
      stop_loss_pct: 0.05,
      take_profit_pct: 0.10,
      t_plus_one: true,
      position_fraction: 1.0,
    },
  )
  assert_eq(tp_res.trades[0].exit_reason, "TAKE_PROFIT")
}

///|
test "risk analytics and position sizing" {
  let res : @moon_ta.ExecutionResult = {
    equity_curve: [1.0, 1.1, 0.99, 0.95, 1.05, 1.15],
    trades: [
      {
        entry_bar: 0,
        exit_bar: 1,
        entry_price: 100.0,
        exit_price: 110.0,
        net_return: 0.10,
        holding_bars: 1,
        exit_reason: "SIGNAL",
      },
      {
        entry_bar: 2,
        exit_bar: 3,
        entry_price: 100.0,
        exit_price: 95.0,
        net_return: -0.05,
        holding_bars: 1,
        exit_reason: "STOP_LOSS",
      },
      {
        entry_bar: 3,
        exit_bar: 4,
        entry_price: 95.0,
        exit_price: 90.0,
        net_return: -0.0526,
        holding_bars: 1,
        exit_reason: "STOP_LOSS",
      },
    ],
    total_fees: 0.003,
  }
  let report = @moon_ta.analyze_execution(res)
  assert_eq(report.total_trades, 3)
  assert_eq(report.max_consecutive_losses, 2)
  assert_eq(report.max_dd_duration, 3)
  assert_true(report.max_drawdown > 0.13)
  assert_true(report.sortino_ratio != 0.0)
  assert_true(report.calmar_ratio > 0.0)

  let k = @moon_ta.kelly_fraction(0.55, 0.10, 0.05, 0.50)
  assert_close(k, 0.325)
  let vs = @moon_ta.volatility_target_size(2.0, 100.0, 0.01, 0.8)
  assert_close(vs, 0.5)
}

///|
test "walk_forward_sma runs rolling out-of-sample folds" {
  let candles : Array[@moon_ta.Candle] = []
  for i = 0; i < 60; i = i + 1 {
    let base = 100.0 + (i % 12).to_double() * 0.8 + i.to_double() * 0.25
    candles.push(
      @moon_ta.Candle::new(base - 0.3, base + 1.0, base - 1.0, base, 1000.0),
    )
  }
  let wf = @moon_ta.walk_forward_sma(
    candles,
    [2, 3],
    [5, 8],
    24,
    12,
    @moon_ta.ExecutionConfig::default(),
  )
  assert_eq(wf.folds.length(), 3)
  assert_true(wf.folds[0].best_slow > wf.folds[0].best_fast)
}

///|
test "parse_ohlcv_csv handles headers, crlf, and malformed lines" {
  let raw = "date,open,high,low,close,volume\r\n" +
    "2026-01-02,10.00,10.50,9.80,10.25,12345.0\r\n" +
    "\r\n" +
    "bad,row,only\r\n" +
    "2026-01-03,10.25,10.00,10.50,10.10,1000.0\r\n" +
    "2026-01-04, 10.20 , 10.80 , 10.10 , 10.60 , 25000.5 \n"
  let bars = @moon_ta.parse_ohlcv_csv(raw)
  assert_eq(bars.length(), 2)
  assert_eq(bars[0].date, "2026-01-02")
  assert_close(bars[0].candle.open, 10.0)
  assert_close(bars[0].candle.high, 10.5)
  assert_close(bars[0].candle.low, 9.8)
  assert_close(bars[0].candle.close, 10.25)
  assert_close(bars[0].candle.volume, 12345.0)
  assert_eq(bars[1].date, "2026-01-04")
  let candles = @moon_ta.csv_bars_to_candles(bars)
  assert_eq(candles.length(), 2)
  assert_close(candles[1].close, 10.6)
}

///|
test "buy_and_hold, donchian breakout, and compare_strategies ranking" {
  let bh = @moon_ta.buy_and_hold_signals(4)
  assert_eq(bh.length(), 4)
  assert_eq(bh[0], @moon_ta.Signal::Buy)
  assert_eq(bh[1], @moon_ta.Signal::Neutral)
  assert_eq(@moon_ta.buy_and_hold_signals(0).length(), 0)

  let candles : Array[@moon_ta.Candle] = [
    @moon_ta.Candle::new(10.0, 10.2, 9.8, 10.0, 100.0),
    @moon_ta.Candle::new(10.0, 10.3, 9.9, 10.1, 100.0),
    @moon_ta.Candle::new(10.1, 10.4, 10.0, 10.3, 100.0),
    @moon_ta.Candle::new(10.3, 11.2, 10.2, 11.0, 200.0),
    @moon_ta.Candle::new(11.0, 11.5, 10.9, 11.4, 200.0),
    @moon_ta.Candle::new(11.4, 11.4, 9.4, 9.5, 300.0),
  ]
  let dc = @moon_ta.donchian_breakout_signals(candles, 3, 2)
  assert_eq(dc.length(), 6)
  assert_eq(dc[3], @moon_ta.Signal::Buy)
  assert_eq(dc[5], @moon_ta.Signal::Sell)

  let cfg = @moon_ta.ExecutionConfig::default()
  let rows = @moon_ta.compare_strategies(candles, [
    { name: "Buy & Hold", signals: @moon_ta.buy_and_hold_signals(6), config: cfg },
    { name: "Donchian(3,2)", signals: dc, config: cfg },
  ])
  assert_eq(rows.length(), 2)
  assert_true(rows[0].report.sharpe_ratio >= rows[1].report.sharpe_ratio)
  assert_true(rows[0].final_equity > 0.0)
}
