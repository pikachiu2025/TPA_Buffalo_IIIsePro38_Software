# XC7A35T_MINI V1.0 pin map (DSD decoder)

Part: **XC7A35T-2FGG484**（同 PCB 也可焊 XC7A50T-FGG484，改 Vivado `part` 即可）

## 板载资源

| 功能 | 原理图网络 | FPGA 管脚 | 说明 |
|------|------------|-----------|------|
| 50 MHz 时钟 | CLK_50M | J19 | BANK15 MRCC |
| KEY2（复位） | KEY_Y1 | Y1 | 按下=0，上拉 |
| KEY3（演示模式） | KEY_AA1 | AA1 | 按下=进入片内 SDM 演示 |
| LED D2 | LED2_J22 | J22 | FPGA 拉低点亮 |
| LED D3 | LED3_H22 | H22 | |
| LED D4 | LED4_G21 | G21 | |
| LED D5 | LED5_G22 | G22 | |
| LED D6 | LED6_F21 | F21 | |
| LED D7 | LED7_D21 | D21 | |

## J29 音频接口（本工程占用）

| 信号 | 方向 | GPIO 网络 | 管脚 | J29 |
|------|------|-----------|------|-----|
| `dsd_clk_i` | 入 | GPIO1_0P | F14 | 2 |
| `dsd_l_i` | 入 | GPIO1_2P | D14 | 6 |
| `dsd_r_i` | 入 | GPIO1_12P | B17 | 7 |
| `i2s_sck_o` | 出 | GPIO1_1P | E14 | 4 |
| `i2s_ws_o` | 出 | GPIO1_3P | E16 | 13 |
| `i2s_sd_o` | 出 | GPIO1_4P | D17 | 15 |

GND 请接 J29 附近地；电平 **3.3 V LVCMOS**。

## LED 含义

| LED | 含义 |
|-----|------|
| D2 | 心跳 |
| D3 | 演示模式（KEY3 按下） |
| D4 | PCM 活动 |
| D5–D7 | PCM 幅度条 |

## 使用方式

1. **演示（无需外接 DSD）**：上电后按住 **KEY3**，D3 亮，D4–D7 随 1 kHz 测试音跳动。
2. **外接原生 DSD**：松开 KEY3，向 J29 送入 `BCLK/DATA_L/DATA_R`；I2S 从同排针输出。
3. **KEY2**：按住复位。
