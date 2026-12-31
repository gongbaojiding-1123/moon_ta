# moon_ta

**纯 MoonBit 零依赖金融技术分析与流式指标引擎**  
*Zero-dependency Financial Technical Analysis & Streaming Indicator Engine in Pure MoonBit.*

[![CI](https://github.com/OWNER/moon_ta/actions/workflows/ci.yml/badge.svg)](https://github.com/OWNER/moon_ta/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

---

## 简介 / Overview

`moon_ta` 是一个面向股票、期货与加密货币行情分析场景的开源技术分析库，完全使用 **MoonBit** 编写，**零外部依赖**。

- **双模式计算**：同时支持面向历史回测的**批量数组 API**，以及面向实时行情推送的**有状态流式 API**（`SmaStream` / `EmaStream` / `RsiStream`）。
- **跨后端编译**：可直接编译运行在 **Wasm / Wasm-GC / JavaScript / Native** 上，适合浏览器端 K 线图表、Node.js 服务、边缘计算以及 AI 量化 Agent 的本地计算底座。
- **边界安全**：所有函数对空数组、非法周期（`period <= 0` 或 `period > len`）、零波动（标准差为 0 / 零亏损 RSI = 100）、零成交量等边界情况均有确定性处理，不会除零或越界崩溃。
- **自带信号与回测评估**：内置金叉/死叉信号检测与收益曲线统计（总收益率、最大回撤、夏普比率、胜率、盈亏比、交易次数）。

---

## 支持指标清单 / Supported Indicators

| 分类 | 函数 / 类型 | 说明 |
| :--- | :--- | :--- |
| **均线 (MA)** | `sma(values, period)` / `SmaStream` | 简单移动平均线（批量 & O(1) 流式） |
| | `ema(values, period)` / `EmaStream` | 指数移动平均线（批量 & O(1) 流式） |
| | `wma(values, period)` | 加权移动平均线 |
| | `vwap(candles)` | 成交量加权平均价 |
| **动量/震荡** | `rsi(values, period)` / `RsiStream` | 相对强弱指标（Wilder 平滑，批量 & 流式） |
| | `macd(values, fast, slow, signal)` | 指数平滑异同移动平均线（含 DIF / DEA / Histogram） |
| | `stochastic(candles, k_period, d_period)` | 随机指标（KD） |
| | `roc(values, period)` | 变动率指标（百分比） |
| | `cci(candles, period)` | 顺势指标（基于 0.015 常数） |
| | `williams_r(candles, period)` | 威廉指标（%R，范围 -100 ~ 0） |
| **波动率/通道** | `true_range(candles)` | 真实波幅（TR） |
| | `atr(candles, period)` | 平均真实波幅（Wilder 平滑） |
| | `bollinger_bands(values, period, mult)` | 布林带（上轨/中轨/下轨/带宽/%B） |
| | `keltner_channel(candles, ema_p, atr_p, mult)` | 肯特纳通道（EMA ± mult × ATR） |
| **成交量** | `obv(candles)` | 能量潮指标 |
| | `mfi(candles, period)` | 资金流量指标（0 ~ 100） |
| **策略/回测** | `cross_over` / `cross_under` | 序列上穿 / 下穿检测 |
| | `sma_crossover_signals(closes, fast, slow)` | 双均线金叉/死叉交易信号 |
| | `evaluate_equity_curve(equity)` | 收益曲线评估（总收益/最大回撤/夏普） |
| | `backtest_signals(closes, signals)` | 单边多头回测统计（含胜率/盈亏比/交易次数） |

---

## 快速开始 / Quick Start

确保已安装 [MoonBit 工具链](https://www.moonbitlang.cn/download/)：

```bash
# 类型与静态检查
moon check

# 运行全部单元测试
moon test

# 验证 JavaScript 后端测试
moon test --target js

# 运行 40 根 K 线完整指标与回测演示
moon run cmd/main
```

---

## 使用示例 / Usage Example

```moonbit
fn example() -> Unit {
  let closes : Array[Double] = [
    10.0, 10.5, 10.2, 10.8, 11.2, 11.0, 11.6, 12.1, 11.9, 12.5,
  ]

  // 批量计算 SMA(5) 与 RSI(6)
  let sma5 = sma(closes, 5)
  let rsi6 = rsi(closes, 6)

  // 有状态流式计算（与批量结果完全一致）
  let stream = SmaStream::new(5)
  let latest = stream.next(12.5)

  // 双均线金叉/死叉信号 + 回测评估
  let signals = sma_crossover_signals(closes, 2, 5)
  let stats = backtest_signals(closes, signals)
  println("Return: \{stats.total_return}, MaxDD: \{stats.max_drawdown}")
  ignore(sma5)
  ignore(rsi6)
  ignore(latest)
}
```

---

## 项目结构 / Project Structure

```text
moon_ta/
├── moon.mod                # 模块元数据（Apache-2.0）
├── moon.pkg                # 库包配置
├── pkg.generated.mbti      # 自动生成的包接口签名
├── types.mbt               # 数据结构定义（Candle, Signal, BandPoint, BacktestStats 等）
├── ma.mbt                  # 均线家族 + SmaStream / EmaStream
├── momentum.mbt            # RSI / RsiStream / MACD / Stochastic / ROC / CCI / Williams %R
├── volatility.mbt          # TR / ATR / Bollinger Bands / Keltner Channel
├── volume.mbt              # OBV / MFI
├── strategy.mbt            # 交叉检测、双均线信号、回测统计引擎
├── ta_test.mbt             # 单元测试（数值基准、流式等价性、边界条件）
├── cmd/main/               # 可运行 CLI 演示程序
├── .github/workflows/ci.yml# GitHub Actions 自动检查/测试/演示
├── LICENSE                 # Apache-2.0 许可证
└── SUBMISSION_GUIDE.md     # 赛事报名与提交指南
```

---

## 数学约定 / Conventions

- **预热期（Warmup）**：指标尚未凑够周期的数据点统一返回 `None`（即 `Array[Double?]`），保证输出数组与输入数组**等长对齐**，避免错位。
- **RSI 与 ATR**：采用经典的 **Wilder's Smoothing** 平滑方法。
- **布林带**：采用样本/总体一致的 `std_dev`（与标准 K 线图库约定一致，使用总体方差 `N`）计算，并同时返回 `bandwidth` 与 `percent_b`。
- **夏普比率**：按周期收益率均值 / 样本标准差计算（未年化，无风险利率设为 0，避免硬编码交易日假设）。

---

## 许可证 / License

本项目采用 [Apache-2.0](LICENSE) 开源许可证。
