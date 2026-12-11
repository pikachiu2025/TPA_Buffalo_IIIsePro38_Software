# Architecture

```text
Native DSD                 DoP (optional)
  dsd_l/r ----+               pcm_l/r --> dop_unpack --> bits
              v
        dsd_bit_mapper (±1)
              v
         cic_decimator
        (N integrators @ bit rate
         ↓ /R
         N combs @ PCM rate)
              v
     parallel PCM L/R  ----+--> external DAC / DSP
              |
              +--> i2s_transmitter --> SCK/WS/SD
```

CIC bit growth ≈ `STAGES * ceil(log2(R*M))`. Default gain shift maps FS ±1 DSD to nearly ±2^(PCM_WIDTH-1).
