# PASM (Assembler) — Tests and Verification

This directory contains the C version of the PASM assembler and a test suite for binary comparison with the original Pascal implementation.

Files of interest
- `pasm.c`, `pasm.exe` (local build)
- `test/test_pasm.ps1` — PowerShell script that runs both the C and Pascal versions of PASM (the latter is expected at `..\..\..\pasm.exe`) and compares their binaries.
- `test/test_simple.asm` — minimal test: LIA, LIB, STP, RTN
- `test/test_complicated.asm` — extended test: opcodes, `.DB`, labels, jumps, calls, expressions, and the `EQU` directive
- `test/test_complicated_2.asm` — extended test with additional features
- `test/test_complicated_3.asm` — test with many instructions and edge cases
- `test/test_case.asm` — `CASE`/`ELSE`/`ENDCASE` tables with forward references and labels whose names are prefixes of already-defined labels

## Building on Windows and Linux

GCC and GNU Make are required. From the `Source/C/pasm` directory, run:

```sh
make
```

On Windows, with GNU Make and GCC (for example, in an MSYS2/MinGW shell), the
target is `pasm.exe`. On Linux, the target is `pasm`, with no file extension.
To compile directly without Make:

```sh
gcc -Wall -Wextra -O2 -std=c99 -o pasm pasm.c
```

Run `make clean` to remove the generated executables.

## Raw binary output

By default, PASM writes the assembled bytes directly, with no header:

```sh
pasm program.asm program.bin
```

The `.ORG` directive sets the start address used when assembling address
references, but the address is not included in the output file. Use `-d` or
`--debug` to generate `debug.txt` during assembly.

## DSK output

Use `--dsk` to create a file compatible with the `SAVE M` command for the
[CE-140F disk drive emulator](https://github.com/ffxx68/Sharp_ce140f_emul).
It prepends a 16-byte DSK header without changing the assembled payload:

```sh
pasm --dsk program.asm program.dsk
pasm --dsk --autostart 0x9C40 program.asm program.dsk
```

The load address is the assembler's `.ORG` start address (zero if omitted).
The auto-start address defaults to that same address; `--autostart` overrides
it with a decimal or `0x` hexadecimal 24-bit value. `--debug` can be used
together with `--dsk`.

Run `test/test_dsk.ps1` to verify the header and raw payload; it accepts an
optional path to the PASM executable.

Run `test/test_expressions.ps1` to verify deferred byte/word expression
operands, including forward `LB(label)` and `HB(label)` references.
Undefined symbols in deferred expressions fail assembly without writing an
output file.

How the test script works
- Run `test/test_pasm.ps1` from the `test` subdirectory, passing the `.asm` filename as a parameter. The script:
  - assembles it with the local C version of PASM, producing `<name>_c.bin` (optionally use `-d` to generate `debug.txt`),
  - assembles the same `.asm` file with the Pascal version of PASM, producing `<name>_pascal.bin`,
  - displays the hex dumps and compares the binaries (`fc /b`).

PowerShell command examples

```powershell
cd test
.\test_pasm.ps1 test_simple.asm
.\test_pasm.ps1 test_complicated.asm
.\test_pasm.ps1 test_complicated_2.asm
.\test_pasm.ps1 test_complicated_3.asm
```

## Test Status

**Tests run and passed:**
- `test_simple.asm` — PASS
- `test_complicated.asm` — PASS
- `test_complicated_2.asm` — PASS
- `test_case.asm` — PASS

**Failed test:**
- `test_complicated_3.asm` — FAIL (many differences between the C and Pascal binaries)

**Notes:**
- The C version produces binaries identical to the Pascal version for the first three tests, as verified with `fc /b`.
- `CASE`/`ENDCASE` tables are supported as in Pascal PASM: `PTC` with the count and end-of-table address patched at `ENDCASE`, `ETC`, `value label` entries, and `ELSE label` entries (address only). An `ELSE` with a forward-referenced label is patched to that label's address (the same fix was applied to `Source\pasm\pasm.dpr`).
- `calcadr` recalculates the parameter length after replacing a resolved label and no longer discards forward references whose names are substrings of already-defined labels (for example, `CPS1` after `LIB_CPS16`).
- C PASM uses the shorter `CAL` encoding for ROM calls below `0x2000`, unlike
  Pascal PASM's `CALL` encoding. Image sizes and relocated addresses may
  therefore differ even when the assembled programs are equivalent.
- Forward expression operands are patched after labels are defined. In
  particular, the lcc2 bounce LCD mapping pointer must resolve to `0xE962`,
  not zero.
- Label handling and the `.DW`, `.DB`, and `.ORG` directives have been aligned with the Pascal version and validated.
- **Still to be verified:**
  - The `.EQU` directive (symbol definition)
- `test_complicated_3.asm` still produces many binary differences; analysis is ongoing.

---
Last updated: 2025-11-25
