# Bounce

This is the `Demos/bounce` PC-1403 demo ported to `lcc2`. The left and right
cursor keys move the paddle; press the break key to exit. The timer-based
random seed from the original assembly version is replaced with a portable
8-bit loop counter. Game state is allocated in fixed internal-RAM locations
16 through 40 rather than on the stack.

From the repository root in PowerShell, preprocess, compile, and assemble:

```powershell
gcc -E -P -nostdinc -I Source\C\lcc2\include Source\C\lcc2\demos\bounce\main.c -o Source\C\lcc2\build\bounce.c
.\Source\C\lcc2\lcc2.exe --target PC1403 Source\C\lcc2\build\bounce.c -o Source\C\lcc2\build\bounce.asm
.\Source\C\lcc2\pasm.exe --dsk Source\C\lcc2\build\bounce.asm Source\C\lcc2\build\bounce.bin
```

NOTE - The (optional) `--dsk` flag creates a file compatible with the CE-140F disk format, 
ready to be uploaded on a SD-card and loaded with a `LOAD M` command, using the [CE-140F disk drive emulator](https://github.com/ffxx68/Sharp_ce140f_emul).

The image occupies `&E030`–`&EB9E`, so the repository's 2 KiB PC-1403
reservation example (`POKE &FF01,&30,&E8`) is not large enough. Before loading, in BASIC PRO
mode, reserve 3 KiB with `POKE &FF01,&30,&EC`, then `NEW` (this erases the
current BASIC program). Transfer the binary to `&E030` and start it with
`CALL &E030`.
