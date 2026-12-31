# moon_ta

**纯 MoonBit 零依赖事件驱动量化回测、风控评估与 Walk-Forward 验证框架**  
*Zero-dependency Event-Driven Backtesting, Risk Analytics & Walk-Forward Validation Engine in Pure MoonBit.*

[![CI](https://github.com/gongbaojiding-1123/moon_ta/actions/workflows/ci.yml/badge.svg)](https://github.com/gongbaojiding-1123/moon_ta/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

---

## 与 `yiii0012/moontalib` 的复用边界与新增能力

> **重要说明（回应评审意见）**：社区已有 `yiii0012/moontalib`（[moontalib-v01](https://github.com/yiii0012/moontalib-v01)）提供 TA-Lib 风格的批量与流式技术指标计算。本项目 **不以重复实现指标为目标**，而是聚焦于指标之上的 **回测撮合、风控评估、仓位管理与样本外验证层**：

| 层级 | `yiii0012/moontalib` | `moon_ta`（本项目核心新增） |
| :--- | :--- | :--- |
| 批量/流式指标（SMA/EMA/RSI/MACD 等） | ✅ 已有 | 作为内置轻量兜底，**可通过 `adapter.mbt` 直接接入外部指标序列** |
| **外部指标适配器（`adapter.mbt`）** | ❌ | ✅ `signals_from_external_series` / `signals_from_dense_series`（自动处理 `NaN` 预热期）/ `threshold_signals` |
| **事件驱动撮合引擎（`execution.mbt`）** | ❌ | ✅ 双边手续费（bps）、滑点、止损/止盈、`T+1` 交易限制、逐笔 `TradeRecord` 与退出原因 |
| **组合风控与仓位（`risk.mbt`）** | ❌ | ✅ `Sortino`、`Calmar`、最大回撤持续期（bars）、最大连亏、期望收益、分数凯利仓位 `kelly_fraction`、ATR 波动率目标仓位 `volatility_target_size` |
| **防过拟合滚动验证（`walk_forward.mbt`）** | ❌ | ✅ 严格时间顺序 `Walk-Forward` 训练集寻优 + 样本外测试集评估 |

---

## 快速开始 / Quick Start

```bash
moon check --deny-warn
moon test
moon test --target js
moon run cmd/main
```

---

## 使用示例：接入外部指标 → 真实成本撮合 → 风控报告

```moonbit
// 1. 直接接入任意外部指标库（如 yiii0012/moontalib）产出的序列，无需重写指标层
let signals = @ta.signals_from_dense_series(external_fast_ma, external_slow_ma)

// 2. 运行含双边手续费(5bps)、滑点(5bps)、5%止损、12%止盈与 A 股 T+1 限制的撮合回测
let cfg = @ta.ExecutionConfig::default()
let exec_res = @ta.run_execution(candles, signals, cfg)

// 3. 输出 Sortino / Calmar / 回撤持续期 / 最大连亏等完整风控报告
let report = @ta.analyze_execution(exec_res)

// 4. 运行 Walk-Forward 滚动样本外验证防过拟合
let wf = @ta.walk_forward_sma(candles, [2, 3, 4], [6, 9, 12], 28, 12, cfg)
```

---

## 项目结构 / Project Structure

```text
moon_ta/
├── moon.mod                # 模块元数据（Apache-2.0）
├── moon.pkg                # 库包配置
├── pkg.generated.mbti      # 自动生成的包接口签名
├── adapter.mbt             # 外部指标库适配层（复用边界）
├── execution.mbt           # 事件驱动撮合引擎（手续费/滑点/止损止盈/T+1）
├── risk.mbt                # 风控分析（Sortino/Calmar/回撤期）与仓位管理（Kelly/ATR）
├── walk_forward.mbt        # Walk-Forward 滚动样本外防过拟合验证
├── types.mbt               # 基础数据结构（Candle, Signal, BacktestStats 等）
├── ma.mbt / momentum.mbt / volatility.mbt / volume.mbt / strategy.mbt  # 零依赖内置参考实现
├── ta_test.mbt             # 16 项单元测试（含适配器、撮合成本、止损止盈、风控与滚动验证）
├── cmd/main/               # 端到端实战案例 CLI（外部指标接入 + Walk-Forward 验证）
└── .github/workflows/ci.yml# GitHub Actions 全绿 CI
```

---

## 许可证 / License

本项目采用 [Apache-2.0](LICENSE) 开源许可证。
