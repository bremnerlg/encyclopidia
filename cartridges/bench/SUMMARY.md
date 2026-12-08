# Speed benchmarks, Qwen3.5-4B on RTX 3050 Laptop 4 GB (2026-11-22)
Generation tok/s on 640-token outputs (ignore_eos), 3 prompt types; acceptance = accepted draft tokens.

| profile / config | VRAM MiB | code | file edit | maths (thinking) | notes |
|---|---|---|---|---|---|
| baseline UD-Q4_K_XL 24K | 3587 | 46.2 | 45.7 | 46.1 | original setup |
| + n-gram (ngram-mod) = profile core | 3587 | 46.0 | 229.3 (acc 0.93) | 45.9 | free: no VRAM cost |
| UD-Q4_K_XL MTP n3 + n-gram 16K = core-mtp16k | 3819 | 79.7 (0.66) | 331.6 (0.94) | 91.2 (0.81) | MTP only fits at 16K with this quant |
| IQ4_XS MTP n3 + n-gram 24K = profile fast | 3742 | 66.4 (0.62) | 355.1 (0.97) | 78.2 (0.79) | full context; slightly smaller quant |
| UD-Q4_K_XL 2 slots (core-p2) | 3658 | 42.4 single | - | - | 2 concurrent: 73.5 aggregate |
Failed (out of VRAM): MTP at 18-24K with UD-Q4_K_XL or Q4_K_M; 4 parallel slots; MTP draft length 4 at 16K.
Router mode does not cancel generation when a client disconnects; llama-server direct does (within ~1 s).
Vote (4 samples) on an easy maths problem: 190 s (np=1, 2048-token budgets) -> 70 s (2 slots, 1024/512 budgets).
