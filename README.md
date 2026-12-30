# Radix4_FFT16_minHW_ASIC
minimal hardware 16-point radix-4 FFT asic design with reused computational blocks following a wafer_space conscious / lower space approach. It uses one small memory, one shared butterfly, and a cheaper way to do the complex multiplication. 

## Radix-4 butterfly

The radix-4 butterfly takes four complex inputs (as pairs of {real,imag}) and gives four complex outputs in same format. Inside, it only adds and subtracts. The only twiddle factor of a 4-point transform is minus j, and multiplying by j just swaps the real and imaginary parts and changes one sign, so no explicit multiplier is needed. 

With inputs x0, x1, x2, x3:

```
A = x0 + x2        C = x0 - x2
B = x1 + x3        D = x1 - x3

Y0 = A + B
Y1 = C - jD
Y2 = A - B
Y3 = C + jD
```

![Radix-4 butterfly](docs/radix4_butterfly.png)

## 16-point FFT

A 16-point FFT is two stages of four butterflies, with a twiddle multiplication in between.

In stage 1, butterfly number l (0 to 3) reads samples l, l+4, l+8 and l+12. Its output number q is multiplied by a twiddle factor of W16 to the power l times q.

In stage 2, butterfly number q reads output q from each of the four stage 1 butterflies. Its outputs are the final results X(q), X(q+4), X(q+8) and X(q+12), already in natural order.

In the figure below, the first number in each twiddle label is the group l and the second number is the output q.

![16-point FFT flow](docs/fft16_flow.png)

Only a few twiddle values are stored which are W1, W2 and W3. The rest are obtained simple swaps and sign changes from these three.
Input data is Q3.12, twiddles are Q15, the output is 16 bits, and each stage divides by 4, so the total scaling is 1/16.

## Architecture

The whole FFT uses one memory of 512 bits (4 banks of 4 registers, 32 bits each, real and imaginary together). Input, intermediate results and final results all are stored and written back carefully within same memory banks.

One radix-4 butterfly is shared by both stages. In stage 1 it reads one whole bank. In stage 2 it reads one register from each of the four banks.

After the butterfly, stage 1 results go through a small block(interim_mapper with twiddle_engine ) that applies the twiddle and writes the result back into the memory. Stage 2 results go through a block(stg2_normalizer) that divides by 4, rounds and saturates, and are written back to the memory.

A small state machine (the fft16_controller with the help of wirings and instantiations in fft16_datapathh file) runs the whole thing in 24 clock cycles. Samples are loaded one per clock, a start flags the beginning of  computation, a done signal flags when it finishes, and the 16 results are read out one at a time.

The imput signal is received serially into parallel registers and the ouput bins are delivered serially from the parallel registers

## Complex multiplication with three multipliers

To multiply a data value (a + jb) by a twiddle (c + jd), the usual way needs four real multiplications:

```
real = a*c - b*d
imag = a*d + b*c
```

The same answer can be found with only three multiplications:

```
k1 = c * (a + b)
k2 = a * (d - c)
k3 = b * (c + d)

real = k1 - k3
imag = k1 + k2
```

The result is exactly the same number, so the output does not change at all. We trade one multiplier for a few small adders, which cost much less area.

In synthesis (sky130 OpenSource PDK, same settings for both), the cell area went from 81,934 square micrometres with four multipliers to 73,160 with three, a saving of about *10.7 percent* . The multiplier took about 60 percent of the original design space, which is why this change was essential.

## Yosys syn

The number of different logic/gate elements were found using the open source tool- Yosys

![yosys run](docs/yosys1.png)

## ASIC implementation

The design was synthesized with Yosys and taken through the full physical flow with LibreLane (OpenROAD underneath) on the open SkyWater 130 nm process (sky130A, high density cells). All scripts and results are in this repo.

### Synthesis

| | 4 multipliers | 3 multipliers |
|---|---|---|
| Chip area (Yosys, sky130) | 81,934 um2 | 73,160 um2 |

Using the three multiplier form saves about 10.7 percent of the area. The result is bit for bit the same as the four multiplier form. Flip-flops: 661 in total, 512 of them are the in-place data store.

Scripts are in `syn/` and logs are in `syn/` and `results/`.

### Layout

![Final layout](results/layout.png)

Clock 40 ns (25 MHz), sky130A, LibreLane Classic flow.

| Item | Result |
|---|---|
| DRC errors | 0 |
| LVS | Passed |
| Antenna | Passed |
| Setup slack, worst corner | +1.07 ns |
| Hold slack, worst corner | +0.13 ns |
| Die area | 213,693 um2 |
| Standard cell area | 95,666 um2 |
| Utilization | 48.4 percent |
| Power (default activity estimate) | 3.4 mW |

Timing was checked at all nine corners (slow, typical and fast, each at min, nominal and max). The configuration is in `pd/config.json` and the numbers are in `results/`.

### Speed

One FFT takes 24 clock cycles to compute, plus 16 cycles to load and 16 cycles to read out. At 40 ns that is 0.96 us of compute.

A first run at 30 ns failed setup in the slowest corner by about 6 ns, so the real limit sits somewhere between 36 and 39 ns. The 40 ns run is the one reported here because it is clean in every corner.

### Notes

- Some max slew and max capacitance warnings appear in the reports. The flow checker reported no violations.
- The area before layout (73,160 um2) is smaller than the placed area (95,666 um2) because layout adds the clock tree, timing repair buffers and tap cells.

### future improvements

- resuse 4+3 cycle to devolep a >>25% faster design by directly throughputting the first butterfly op of stg1 into twiddle_engine while only storing the other 3 Bfly o/p's in temp registerss and overlapping stg 1 intermediate operation with stg2 to save another three clock cycles
- perform spice operations and density analysis
