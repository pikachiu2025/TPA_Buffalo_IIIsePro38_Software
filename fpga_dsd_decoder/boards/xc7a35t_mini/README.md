# XC7A35T_MINI V1.0 板级适配

把通用 DSD→PCM 解码器落到 **XC7A35T_MINI V1.0**（Artix-7 `XC7A35T-2FGG484`，同板可换 50T）。

## 快速验证（无需外接音频）

1. Vivado 生成并下载 bitstream  
2. 按住 **KEY3** 进入片内 1 kHz 演示  
3. **D3** 亮 = 演示模式；**D4–D7** 随 PCM 幅度变化；**D2** 心跳  
4. **KEY2** = 复位  

## Vivado

```bash
vivado -mode batch -source fpga_dsd_decoder/boards/xc7a35t_mini/vivado/create_project.tcl
# 或一键到 bitstream：
vivado -mode batch -source fpga_dsd_decoder/boards/xc7a35t_mini/vivado/build.tcl
```

若核心是 **XC7A50T**，编辑 `create_project.tcl` 中 `set part xc7a50tfgg484-2`。

## 外接原生 DSD

松开 KEY3，按 [docs/pinout.md](docs/pinout.md) 把 DSD BCLK / DATA_L / DATA_R 接到 **J29**，I2S 从同排针输出。

默认：`DECIMATION=64` → PCM 率 = 位时钟/64（DSD64@2.8224 MHz → 44.1 kHz）。

## 仿真（演示路径）

```bash
./fpga_dsd_decoder/boards/xc7a35t_mini/scripts/sim_board.sh
```
