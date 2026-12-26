# Parameterized Asynchronous FIFO with Clock Domain Crossing (CDC) Verification

## 1. Project Overview

This project implements a parameterized Asynchronous FIFO (First-In, First-Out) using Verilog/SystemVerilog.

The FIFO enables reliable data transfer between two independent clock domains using Gray-coded pointers and two-stage synchronizers. The design includes reset synchronization, self-checking verification, timing analysis, CDC analysis, and FPGA implementation reports.

The project was developed and analyzed using **AMD Vivado 2025.1**.

## 2. Key Features

- Parameterized FIFO data width and depth.
- Independent write and read clock domains.
- Binary and Gray-coded read/write pointers.
- Two-stage synchronizers for pointer-domain crossing.
- Asynchronous reset assertion with synchronous reset deassertion.
- Full and empty flag generation.
- Protection against FIFO overflow and underflow.
- SystemVerilog self-checking testbench.
- Randomized and concurrent read/write verification.
- Gray-code transition monitoring.
- Assertions and functional coverage constructs.
- Timing, utilization, power, and CDC analysis.

## 3. Design Architecture

The FIFO uses separate write and read clock domains.

- Write clock: 100 MHz (10 ns period).
- Read clock: approximately 71.43 MHz (14 ns period).

Binary pointers manage memory addressing, while Gray-coded pointers are synchronized across clock domains to reduce the risk of incoherent multi-bit transitions.

Two-stage synchronizers are used for pointer crossings, with `ASYNC_REG` attributes applied to synchronizer registers.

## 4. Project Structure

| File | Description |
|---|---|
| `async_fifo.sv` | Top-level asynchronous FIFO |
| `fifo_memory.sv` | FIFO storage |
| `gray_code.sv` | Binary-to-Gray code conversion logic |
| `synchronizer.sv` | Two-stage CDC synchronizer |
| `reset_synchronizer.sv` | Reset synchronization |
| `async_fifo_tb.sv` | SystemVerilog verification testbench |
| `*.xdc` | Timing and CDC bus-skew constraints |
| `reports/` | Implementation and analysis reports |

## 5. Verification

The self-checking testbench includes:

- FIFO fill and full-flag verification.
- FIFO drain and empty-flag verification.
- Randomized write/read transactions.
- Concurrent read and write operations.
- Overflow protection testing.
- Underflow protection testing.
- Reset during operation.
- Post-reset recovery testing.
- Scoreboard-based data comparison.
- Gray-code one-bit transition monitoring.
- Assertions for important FIFO safety conditions.
- Functional coverage constructs for full and empty states.

The testbench was executed in Vivado behavioral simulation.

## 6. FPGA Implementation Results

**Implementation target:** AMD Artix-7 `xc7a35tcpg236-1`

The selected FPGA part was used as the synthesis and implementation target. No physical FPGA board validation is claimed.

### Timing Summary

| Parameter | Result |
|---|---:|
| Setup WNS | +0.691 ns |
| Setup TNS | 0.000 ns |
| Setup failing endpoints | 0 |
| Hold WHS | +0.079 ns |
| Hold TNS | 0.000 ns |
| Hold failing endpoints | 0 |
| Pulse-width slack | +3.750 ns |

Vivado reported that all user-specified timing constraints were met.

### Resource Utilization

| Resource | Utilization |
|---|---:|
| Slice LUTs | 29 |
| Slice Registers | 44 |
| LUTs used as memory | 6 |
| Block RAM | 0 |
| DSP | 0 |
| Bonded I/O | 23 / 106 |

The FIFO memory was implemented using distributed resources in this configuration.

## 7. CDC and Bus-Skew Analysis

CDC analysis identified:

- 2 CDC-3 informational findings.
- 2 CDC-6 warnings.
- 0 CDC-10 critical findings.

The pointer crossings use Gray-coded pointers and two-stage synchronizers. The remaining CDC-6 findings are documented for review; this analysis should not be interpreted as complete CDC signoff.

### Bus-Skew Results

| Crossing | Requirement | Actual Skew | Result |
|---|---:|---:|---|
| Write clock to read clock | 10.000 ns | 0.958 ns | MET |
| Read clock to write clock | 10.000 ns | 0.746 ns | MET |

Both implemented bus-skew constraints were met.

The clock interaction report also confirmed that the two clock domains were recognized as asynchronous.

## 8. Power Analysis

Power estimation was performed on the routed implementation using simulation activity data (SAIF).

| Parameter | Estimated Power |
|---|---:|
| Total On-Chip Power | 0.074 W |
| Dynamic Power | 0.004 W |
| Device Static Power | 0.070 W |

SAIF annotation matched 61 of 117 design nets (approximately 52%). Vivado reported a High confidence level for the estimate.

**Note:** These values are tool-generated FPGA power estimates, not measurements from physical hardware. SAIF annotation was partial.

## 9. Analysis and Reports

The project includes reports covering:

- Timing summary.
- FPGA resource utilization.
- Power estimation using simulation activity.
- Switching activity.
- CDC analysis.
- CDC bus-skew analysis.
- Clock interaction.
- Timing methodology.
- Timing exceptions.

The methodology report contains external input/output delay warnings for certain ports. These interface timing assumptions have not been fully modeled, and the design has not undergone complete physical hardware or CDC signoff.

## 10. Tools Used

- Verilog HDL
- SystemVerilog
- AMD Vivado 2025.1
- Xilinx Artix-7 implementation target
- SystemVerilog simulation and assertions
- XDC timing constraints
- SAIF-based switching activity analysis

## 11. Limitations and Future Work

- Validate the design on physical FPGA hardware.
- Review remaining CDC-6 findings and complete an appropriate CDC signoff process.
- Refine external interface timing assumptions.
- Improve SAIF annotation coverage.
- Extend verification with additional corner-case and randomized scenarios.

---

**Project Focus:** RTL Design | Asynchronous FIFO | Clock Domain Crossing | SystemVerilog Verification | FPGA Implementation