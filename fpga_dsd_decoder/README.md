# FPGA DSD 解码器

可综合的 Verilog DSD（Direct Stream Digital）→ PCM 解码器，适合在 FPGA 上做原生 DSD 前端，或接到 Buffalo / ES9038 一类 DAC 之前做协议转换与监测。

## 功能

| 模块 | 作用 |
|------|------|
| `dsd_bit_mapper` | DSD 1-bit → ±1 |
| `cic_decimator` | Hogenauer CIC 抽取滤波 |
| `dsd_channel` | 单声道路径 |
| `dsd_decoder` | 立体声 + 可选 I2S 主发送 |
| `dop_unpack` | DoP（DSD over PCM）解包 |
| `dsd_decoder_top` | Native DSD / DoP 二选一顶层 |

## 典型参数

- **DSD64**（2.8224 MHz）+ `DECIMATION=64` → **44.1 kHz / 24-bit PCM**
- DSD64 + `DECIMATION=32` → 88.2 kHz
- DSD128 + `DECIMATION=64` → 88.2 kHz

CIC 默认：`STAGES=4`，`M=1`。增益按 `(R·M)^N` 右移后饱和到 `PCM_WIDTH`。

## 端口（`dsd_decoder`）

```text
dsd_clk, rst_n, dsd_enable
dsd_l, dsd_r                 // 原生 1-bit DSD
pcm_valid, pcm_l, pcm_r      // 并行 PCM
i2s_sck, i2s_ws, i2s_sd      // I2S master（可关）
```

## 仿真

```bash
chmod +x fpga_dsd_decoder/scripts/sim.sh
./fpga_dsd_decoder/scripts/sim.sh
python3 fpga_dsd_decoder/scripts/analyze_pcm.py fpga_dsd_decoder/sim_build/pcm_out.csv
```

测试台用一阶 ΔΣ 把 1 kHz 正弦调制成 DSD64，经 CIC 还原后检查摆幅与能量。

## 集成提示

1. `dsd_clk` 用干净的位时钟；`dsd_enable` 可做 mute / 时钟丢失门控。
2. CIC 通带有 sinc 下垂；Hi-Fi 用途可在后级加补偿 FIR（本仓库未含）。
3. DoP 模式：`INPUT_MODE=1`，PCM 字间需有足够 `dsd_clk` 周期串出 16 bit。
4. 与 ES9038Pro：本模块可作协议/监测路径；片内 DSD 解码仍由 ESS 完成。

## 板级适配：XC7A35T_MINI V1.0

见 [`boards/xc7a35t_mini/`](boards/xc7a35t_mini/)：J19 50 MHz 时钟、KEY2/KEY3、D2–D7、J29 DSD/I2S 管脚约束，以及 Vivado 工程脚本。按住 KEY3 可跑片内演示音。

## 目录

```text
fpga_dsd_decoder/
  rtl/           可综合 RTL
  tb/            仿真激励
  scripts/       sim.sh / analyze_pcm.py
  boards/xc7a35t_mini/   Artix-7 Mini 板级顶层 + XDC + Vivado
  README.md
```
