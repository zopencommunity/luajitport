[![Automatic version updates](https://github.com/zopencommunity/LuaJITport/actions/workflows/bump.yml/badge.svg)](https://github.com/zopencommunity/LuaJITport/actions/workflows/bump.yml)

# LuaJIT

LuaJIT — a Just-In-Time Compiler for Lua.

This port builds LuaJIT 2.1 for z/OS with the **interpreter**, the **JIT compiler** and
the **FFI**.

## What you get

- `luajit`: the LuaJIT command (Lua 5.1 language with LuaJIT extensions, `bit` library,
  bytecode with `luajit -b`).
- `libluajit-5.1.a`, the DLL `libluajit-5.1.so` with its side deck `libluajit-5.1.x`, the
  headers in `include/luajit-2.1` and `luajit.pc`, to embed LuaJIT in C/C++ programs.
  Link with `libluajit-5.1.x` to use the DLL; `.env` adds `lib` to `LIBPATH`. `luajit`
  itself uses the DLL, so Lua C modules (DLLs linked with `libluajit-5.1.x`) share its
  copy of LuaJIT. Ports built with zopen against `luajit` link with the DLL.
- The `jit.*` modules in `share/luajit-2.1` (`.env` adds them to `LUA_PATH`).
- The FFI library (`require("ffi")`): C data types, calls to C functions with the XPLINK64
  calling convention (also varargs, structs by value and complex numbers) and Lua
  callbacks.

Lua scripts can be ASCII/UTF-8 or EBCDIC: tagged files (for example IBM-1047) are
converted, untagged EBCDIC files are detected by zoslib. Files that `luajit` writes are
tagged ISO8859-1.

## Limitations

- The JIT compiler (s390x backend, new in this port) compiles the common Lua and FFI
  operations. Traces that need something it does not support yet are aborted and the
  code runs in the interpreter, as on other platforms (`luajit -jv` shows why).
- Signals that arrive while Lua code runs (interpreted or compiled) are delivered at the
  next system call; while C code called from Lua runs, they are delivered right away.
  The sampling profiler (`jit.p`, `jit.profile`) therefore uses a timer thread on z/OS.
- `ffi.C` finds functions that the program or its DLLs export (`dlsym()`) and the common
  C library and POSIX functions from a built-in table, because the C runtime does not
  export them. Other C runtime functions are not found by name. `ffi.load()` loads DLLs;
  their functions must be exported. `ffi.os` is `"POSIX"`; C declarations written for
  Linux (struct layouts, constants) may not match z/OS.
- `long double` and vector types are not supported in C calls; FFI calls with more than
  34 argument slots raise an error.
- Language Environment cannot extend the stack while LuaJIT's interpreter runs, so very
  deep nesting of C and Lua calls (for example a `string.gsub` callback that calls itself)
  is limited by the initial stack. `luajit` starts with `STACK64(16M,1M,128M)` (more than
  6000 levels). Programs that embed LuaJIT should set a larger initial `STACK64` too, and
  `HEAPPOOLS64(ON)`, which makes LuaJIT's many small allocations much faster.

## How it is built

LuaJIT does not support s390x upstream. The port uses:

- `patches/0001-s390x-support-PR631.patch`: the s390x interpreter from
  [LuaJIT PR #631](https://github.com/LuaJIT/LuaJIT/pull/631) (Linux on IBM Z).
- `patches/0002-zos-interpreter-XPLINK-glue.patch`, `patches/0003-zos-build-fixes.patch`,
  `patches/0004-zos-faster-arithmetic-and-LE-options.patch` and
  `patches/0005-zos-ffi.patch`:
  z/OS support. The interpreter keeps its own register conventions and converts at the
  boundaries to the XPLINK64 calling convention of the C code. It calls C functions
  through a table of function descriptors (the GOT that LuaJIT already has for MIPS).
  `buildvm -m hlasm` writes the interpreter as HLASM source, which is assembled with
  `as -mgoff`.
- `patches/0006-zos-jit.patch`: the JIT compiler backend for s390x (Linux and z/OS) and
  the disassembler module `jit.dis_s390x` for `luajit -jdump`. Traces call C functions
  through the same XPLINK64 glue as the interpreter, with a general trampoline for
  signatures that do not fit the ELF-style register setup of the backend.

The LuaJIT sources are pinned to a commit of the v2.1 branch (`LUAJIT_COMMIT` in
`buildenv`). The version is `2.1.<commit time>`, as in LuaJIT itself (`LUAJIT_RELVER`).
To update, change both values together.

`tests/smoke.lua` is run as the check of `zopen build`.
