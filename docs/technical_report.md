# Sentinel: FPGA-Based SECDED-Protected Serial Communication System

## 1. Introduction

Sentinel is an FPGA-based digital communication system designed to demonstrate reliable data transmission in the presence of transmission errors.

The system transfers 4-bit commands over a serial communication channel. Before transmission, each command is encoded using an 8-bit SECDED code. At the receiving end, the encoded data is decoded to recover the original command while identifying and handling transmission errors.

The design is implemented in Verilog and targets the Digilent Basys 3 FPGA development board.

The main objectives are:

- Implement a complete serial transmitter and receiver.
- Integrate SECDED encoding and decoding into the communication path.
- Demonstrate correction of single-bit errors and detection of double-bit errors.
- Provide configurable error injection for testing.
- Integrate the communication system with physical FPGA inputs and outputs.
- Verify the design through simulation and hardware demonstrations.

## 2. System Overview

Sentinel consists of four major functional subsystems:

1. Input conditioning
2. Protected serial communication
3. Error correction
4. Application and system control

The overall data flow is:

1. A user selects a command using the board switches.
2. The transmitter encodes the 4-bit command into an 8-bit SECDED codeword.
3. An error mask is applied to the encoded word to simulate transmission errors.
4. The resulting word is transmitted serially.
5. The receiver reconstructs the 8-bit word.
6. The SECDED decoder checks the received word and attempts correction where possible.
7. A valid decoded command is passed to the application controller.
8. Status indicators report whether the frame was received without errors, corrected, or rejected.

The system uses a loopback communication path, connecting the transmitter output to the receiver input internally.

## 3. Hardware Platform and Interface

### 3.1 Target Platform

| Property | Configuration |
|---|---|
| FPGA development board | Digilent Basys 3 |
| HDL | Verilog |
| System clock | 100 MHz |
| Clock period | 10 ns |
| Error-correction code | SECDED (8,4) |

### 3.2 Inputs

| Signal | Description |
|---|---|
| `clk` | 100 MHz system clock |
| `btnC` | Initiates transmission |
| `btnU` | System reset |
| `sw[3:0]` | 4-bit command input |
| `sw[11:4]` | 8-bit error injection mask |

The remaining switches are unused.

### 3.3 Outputs

| Signal | Description |
|---|---|
| `led[7:0]` | Application LED pattern |
| `led[8:9]` | Unused |
| `led[10]` | Serial communication line |
| `led[11]` | Transmitter busy indicator |
| `led[12]` | Receiver busy indicator |
| `led[13]` | Error-free reception indicator |
| `led[14]` | Corrected-error indicator |
| `led[15]` | Rejected-frame indicator |

## 4. Input Conditioning

Physical push buttons can produce unstable signals due to mechanical contact bounce. In addition, asynchronous external inputs must be synchronized before they are used by synchronous logic.

Sentinel uses three input-conditioning modules.

### 4.1 Synchronizer

The synchronizer uses a two-flip-flop structure to reduce the risk of metastability propagating into the rest of the synchronous design.

It is used to synchronize the external reset input before it is consumed by the internal logic.

### 4.2 Debouncer

The debouncer ensures that a button input remains stable for a configured number of clock cycles before accepting a change.

The configured stability interval is:

\[
T_{\text{debounce}} =
\frac{1{,}000{,}000}{100{,}000{,}000}
= 0.01\text{ s}
= 10\text{ ms}
\]

This filters short transitions caused by mechanical button bounce.

### 4.3 Edge Detector

The edge detector identifies transitions in a conditioned button signal and generates a one-cycle pulse.

This allows a button press to initiate a single transmission rather than repeatedly triggering while the button remains held.

### 4.4 Button Conditioner

The button conditioner integrates synchronization, debouncing, and edge detection into a single input-processing path.

## 5. Protected Serial Communication

The communication subsystem consists of a protected transmitter, a serial transmitter, a serial receiver, and a protected receiver.

### 5.1 SECDED Encoding

The input command contains four data bits. The SECDED encoder converts these into an eight-bit codeword.

The additional bits provide parity information that allows the receiver to identify and handle transmission errors.

SECDED provides the following guarantees:

| Number of corrupted bits | Capability |
|---:|---|
| 0 | Detects an error-free codeword |
| 1 | Corrects the corrupted bit |
| 2 | Detects the error |
| More than 2 | No general correction or detection guarantee |

The design therefore guarantees single-bit correction and double-bit error detection, but does not guarantee correct handling of arbitrary multi-bit corruption.

### 5.2 Error Injection

To evaluate the error-correction mechanism, Sentinel supports configurable error injection.

Let:

- \(C\) be the encoded 8-bit codeword.
- \(M\) be the 8-bit error mask.
- \(R\) be the resulting word sent through the serial channel.

The transmitted word is:

\[
R = C \oplus M
\]

A set bit in the mask flips the corresponding bit in the encoded word.

This allows controlled testing of error-free, single-bit-error, and double-bit-error scenarios without requiring a physically noisy communication channel.

### 5.3 Serial Transmitter

The serial transmitter converts the 8-bit channel word into a UART-style frame.

The frame format is:

| Field | Size | Description |
|---|---:|---|
| Start bit | 1 bit | Indicates the beginning of a frame |
| Data | 8 bits | Encoded data, transmitted LSB-first |
| Stop bit | 1 bit | Indicates the end of a frame |

The transmitter uses a finite-state machine with the following states:

- `IDLE`
- `WAIT_TICK`
- `START`
- `DATA`
- `STOP`

The transmitter sends the least significant data bit first.

### 5.4 Serial Receiver

The serial receiver reconstructs the transmitted 8-bit word.

Its finite-state machine uses the following states:

- `WAIT_START`
- `RECEIVE_DATA`
- `CHECK_STOP`

The receiver detects the start bit, samples the eight data bits, and checks the stop bit.

It produces a word-valid indication when a complete frame is received and reports framing errors when the stop-bit check fails.

### 5.5 Protected Receiver

The protected receiver passes the reconstructed word to the SECDED decoder.

The decoded command is accepted only when the received frame and decoded data are both valid.

This prevents an invalid or rejected communication frame from being passed to the application controller.

## 6. Error-Correction Implementation

The error-correction subsystem contains the SECDED encoder and decoder, along with supporting modules for comparisons, counting, and Hamming-distance calculations.

### 6.1 SECDED Encoder

The encoder takes a four-bit input command and generates an eight-bit SECDED codeword.

The generated parity information enables the receiver to determine whether the received word is valid or has suffered corruption.

### 6.2 SECDED Decoder

The decoder analyzes the received codeword and determines whether correction is possible.

Its behavior is designed around the SECDED guarantees:

- Error-free codewords are decoded directly.
- Single-bit errors are corrected before extracting the command.
- Double-bit errors are detected and rejected.

The decoder also produces validity and correction-status information for the surrounding communication logic.

### 6.3 Supporting Logic

The error-correction directory also contains helper modules for:

- Hamming-distance calculation.
- Equality comparison.
- Threshold comparison.
- Bit counting.
- Full-adder logic.

The Hamming-distance module calculates the number of differing bit positions between two 8-bit values.

For two words \(A\) and \(B\), their Hamming distance is:

\[
d_H(A,B) = \operatorname{popcount}(A \oplus B)
\]

This provides a useful measure of how many bit positions differ between the words.

## 7. Application and Control Logic

### 7.1 Top-Level Integration

The top-level module, `sentinel_top`, connects the input-conditioning, communication, error-correction, and application subsystems.

It also distributes timing signals and connects internal status signals to the board LEDs.

### 7.2 Tick Generator

The tick generator produces periodic enable pulses using a configurable cycle count.

It is used to control serial transmission timing and LED animation timing.

### 7.3 LED Controller

The LED controller interprets successfully received commands and updates the application LED pattern.

The supported commands are:

| Command | Operation |
|---|---|
| `0000` | All application LEDs off |
| `0001` | All application LEDs on |
| `0010` | Alternating LED pattern |
| `0011` | Chasing LED pattern |

The animation modes update their patterns when an animation tick is received.

Unsupported commands do not change the current application mode.

### 7.4 Status Register

The status register maintains status information for the communication system.

The board exposes three status indicators:

- Error-free reception.
- Successful correction of an erroneous codeword.
- Rejection of an invalid or uncorrectable frame.

These indicators provide a visible way to observe the behavior of the error-correction system.

## 8. Timing Configuration

The system operates from a 100 MHz clock with a period of 10 ns.

The main timing parameters are:

| Parameter | Clock cycles | Duration |
|---|---:|---:|
| `STABLE_CYCLES` | 1,000,000 | 10 ms |
| `BIT_CYCLES` | 10,000,000 | 100 ms |
| `ANIM_CYCLES` | 25,000,000 | 250 ms |

The serial bit duration is:

\[
T_{\text{bit}} =
\frac{10{,}000{,}000}{100{,}000{,}000}
= 0.1\text{ s}
\]

A complete serial frame contains ten bits, so its nominal transmission duration is:

\[
T_{\text{frame}} = 10 \times 0.1 = 1\text{ s}
\]

The LED animation interval is 250 ms per animation step.

## 9. Verification and Testing

The design is verified using a Verilog testbench that exercises the integrated communication and application logic.

The test scenarios include:

1. System reset.
2. Button conditioning and debounce behavior.
3. Error-free serial transmission.
4. Single-bit error correction.
5. Double-bit error detection and rejection.
6. Unsupported command handling.
7. Recovery after rejected frames.
8. Reset during an active transmission.
9. Exhaustive testing of all eight possible single-bit error masks.
10. Exhaustive testing of all 28 possible two-bit error masks.

The exhaustive single-bit and double-bit tests exercise the complete set of error masks with Hamming weights one and two, respectively.

The testbench also checks serial framing and data transmission behavior.

Simulation evidence is stored in `simulation/images/` and `simulation/results/`.

## 10. Synthesis Results

The synthesis results for the design are:

| Resource | Utilization |
|---|---:|
| Look-Up Tables (LUTs) | 124 |
| Flip-Flops (FFs) | 131 |
| Block RAM | 0 |
| DSP Blocks | 0 |
| I/O Pins | 31 |

The design uses LUTs and flip-flops to implement its control, communication, and error-correction logic. It does not require block RAM or DSP resources.

The synthesis screenshots and RTL schematic are available under `results/synthesis/`.

## 11. Hardware Demonstration

The hardware demonstrations exercise the system on the Basys 3 board.

The demonstrated scenarios include:

- Input selection and conditioning.
- Error-free command transmission.
- Successful correction of a single-bit error.
- Detection and rejection of a double-bit error.
- Handling of unsupported commands.
- Recovery and subsequent valid communication.

The corresponding hardware photographs are available under `results/hardware/`.

## 12. Conclusion

Sentinel demonstrates the integration of error-correcting codes with a complete FPGA-based serial communication system.

The project combines synchronous digital design, finite-state machines, input conditioning, serial communication, SECDED encoding and decoding, and application-level control.

By supporting configurable error injection and testing the complete set of single-bit and double-bit error masks, the system provides a practical demonstration of the capabilities and limitations of SECDED error correction.

The result is a modular hardware design that can serve as a foundation for further exploration of reliable digital communication systems.
