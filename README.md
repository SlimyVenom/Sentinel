# Sentinel
### FPGA-Based SECDED-Protected Serial Communication System

Sentinel is an FPGA-based communication system that demonstrates reliable serial data transmission using **SECDED (Single Error Correction, Double Error Detection)** error-correcting codes.

Implemented in Verilog and designed for the Basys 3 FPGA development board, Sentinel transmits 4-bit commands over a serial communication channel. Before transmission, each command is encoded into an 8-bit SECDED codeword. The receiver decodes the received codeword, corrects single-bit errors, and detects double-bit errors.

The system combines digital communication, error correction, input conditioning, and FPGA-based application logic into one integrated hardware design.

## Features

- **SECDED error correction:** Corrects all single-bit errors and detects all double-bit errors in an 8-bit codeword.
- **Serial communication:** UART-style transmission using a start bit, eight data bits, and a stop bit.
- **Error injection:** Configurable error masks allow controlled corruption of transmitted codewords.
- **Input conditioning:** Synchronization, debouncing, and edge detection for reliable push-button input.
- **Application logic:** Received commands control LED patterns on the FPGA board.
- **Status monitoring:** LEDs indicate error-free reception, corrected errors, and rejected frames.
- **Verification:** A Verilog testbench exercises normal transmission, error correction, error detection, and recovery scenarios.

## System Architecture

The design is organized into four main functional areas:

1. **Input conditioning** — synchronizes and debounces physical button inputs and detects button presses.
2. **Protected communication** — encodes commands, transmits serial data, receives the frame, and performs SECDED decoding.
3. **Error correction** — implements the SECDED encoder and decoder and supporting logic.
4. **Application and control** — interprets received commands, controls LED patterns, and maintains system status.

See [`docs/architecture/`](docs/architecture/) for the architecture diagrams.

## Hardware Interface

| Board input/output | Function |
|---|---|
| `clk` | 100 MHz system clock |
| `btnC` | Initiates command transmission |
| `btnU` | Resets the system |
| `sw[3:0]` | Selects the 4-bit command |
| `sw[11:4]` | Selects the 8-bit error mask |
| `led[7:0]` | Displays the application LED pattern |
| `led[10]` | Serial communication line |
| `led[11]` | Transmitter busy indicator |
| `led[12]` | Receiver busy indicator |
| `led[13]` | Error-free reception indicator |
| `led[14]` | Corrected-error indicator |
| `led[15]` | Rejected-frame indicator |

LEDs 8 and 9 are unused.

## Command Set

| Command | Operation |
|---|---|
| `0000` | Turn all application LEDs off |
| `0001` | Turn all application LEDs on |
| `0010` | Alternate LED pattern |
| `0011` | Chase LED pattern |

Unsupported commands do not change the current application mode.

## Timing Configuration

The design uses a 100 MHz clock and the following timing parameters:

| Parameter | Value | Purpose |
|---|---:|---|
| `STABLE_CYCLES` | 1,000,000 | Button debounce interval (10 ms) |
| `BIT_CYCLES` | 10,000,000 | Serial bit duration (0.1 s) |
| `ANIM_CYCLES` | 25,000,000 | LED animation interval (0.25 s) |

A serial frame contains ten bits: one start bit, eight data bits, and one stop bit.

## Repository Structure

```text
Sentinel/
├── bitstream/
│   └── sentinel_top.bit
├── constraints/
│   └── basys3.xdc
├── docs/
│   ├── architecture/
│   │   ├── block_diagram.png
│   │   └── design_hierarchy.png
│   └── technical_report.md
├── results/
│   ├── hardware/
│   └── synthesis/
├── simulation/
│   ├── images/
│   ├── results/
│   └── sentinel_top_tb.v
└── src/
    ├── communication/
    ├── control/
    ├── error_correction/
    └── input/
```

## Verification and Results

The testbench covers:

- Reset and input-conditioning behavior.
- Error-free serial communication.
- Single-bit error correction.
- Double-bit error detection and rejection.
- Unsupported command handling.
- Recovery after rejected frames.
- Exhaustive testing of all eight single-bit error masks and all 28 two-bit error masks.
- Reset during transmission.

Hardware demonstrations and synthesis results are available under [`results/`](results/). Simulation evidence is available under [`simulation/`](simulation/).

## Technical Documentation

For a detailed explanation of the architecture, communication protocol, SECDED implementation, timing, verification, and synthesis results, see [`docs/technical_report.md`](docs/technical_report.md).

## Target Platform

- **FPGA board:** Digilent Basys 3
- **HDL:** Verilog
- **System clock:** 100 MHz
- **Error-correction scheme:** SECDED (8,4)

## License

No license has been specified yet.
