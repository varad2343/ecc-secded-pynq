# ECC_MAPPING.md — Extended Hamming (13,8) SEC-DED code

Code: extended Hamming (13,8), even parity. 8 data bits, 4 Hamming parity bits (P1, P2, P4, P8), 1 overall parity bit (P0).

## 1. Bit mapping

Rule: `codeword[N-1]` is Hamming position N. P0 is the extra overall-parity bit at index 12.

| Index | Hamming position | Bit |
|------:|-----------------:|-----|
| 0  | 1  | P1 |
| 1  | 2  | P2 |
| 2  | 3  | D0 |
| 3  | 4  | P4 |
| 4  | 5  | D1 |
| 5  | 6  | D2 |
| 6  | 7  | D3 |
| 7  | 8  | P8 |
| 8  | 9  | D4 |
| 9  | 10 | D5 |
| 10 | 11 | D6 |
| 11 | 12 | D7 |
| 12 | (P0) | P0 |

Packed form used in `ecc_encoder.v`: `codeword = {p0, d7, d6, d5, d4, p8, d3, d2, d1, p4, d0, p2, p1}`.

## 2. Encoder equations

- P1 = D0 ^ D1 ^ D3 ^ D4 ^ D6
- P2 = D0 ^ D2 ^ D3 ^ D5 ^ D6
- P4 = D1 ^ D2 ^ D3 ^ D7
- P8 = D4 ^ D5 ^ D6 ^ D7
- P0 = XOR of all other 12 bits, so the whole 13-bit word has even parity.

## 3. Decoder

Syndrome `{S3,S2,S1,S0}` is built from codeword indices:

- S0: indices 0, 2, 4, 6, 8, 10
- S1: indices 1, 2, 5, 6, 9, 10
- S2: indices 3, 4, 5, 6, 11
- S3: indices 7, 8, 9, 10, 11

`overall_mismatch` = XOR of all 13 bits (1 means odd parity).

| Syndrome | Overall mismatch | Decoder outcome |
|---|---|---|
| 0 | 0 | No error |
| 0 | 1 | P0 itself flipped: parity bit corrected, data unchanged (`err_parity_corrected`) |
| 1..12 | 1 | Single error at that Hamming position: corrected (`err_single_corrected`) |
| non-zero | 0 | Double error: detected, not corrected (`err_double`) |
| 13..15 | 1 | Impossible syndrome: uncorrectable (`err_invalid`) |

Flags in `ecc_decoder.v`:

- `err_uncorrectable = err_double | err_invalid`
- `data_valid = ~err_uncorrectable`
- When uncorrectable, `data_out` carries the raw (uncorrected) data bits. Do not trust it; `data_valid` is 0.

Syndrome value → flipped bit:

| Syndrome | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Bit | P1 | P2 | D0 | P4 | D1 | D2 | D3 | P8 | D4 | D5 | D6 | D7 |

Corrected data bits are taken from indices 11, 10, 9, 8, 6, 5, 4, 2 (D7 down to D0).

## 4. Worked example (matches the hardware run on 16-11-2026)

Data = `0xA5` = 1010 0101.

- P1 = 1, P2 = 1, P4 = 0, P8 = 0, P0 = 0
- Codeword = `0x0A27`

| Case | Flipped indices | Received word | Syndrome | Result |
|---|---|---|---|---|
| Clean | none | 0x0A27 | 0 | data A5, no error |
| Single | 6 (position 7, D3) | 0x0A67 | 7 | corrected back to A5 |
| Double | 6 and 2 (positions 7 and 3) | 0x0A63 | 4 (7 XOR 3), overall parity even | double error flagged, data_out = AC (raw), data_valid = 0 |

## 5. Limitation (viva point)

Three or more flipped bits can break the guarantee. With odd overall parity and a syndrome in 1..12, the decoder treats it as a single error and may silently miscorrect. SEC-DED guarantees correction of 1 bit and detection of 2 bits only.
