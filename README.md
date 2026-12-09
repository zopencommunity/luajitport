[![Automatic version updates](https://github.com/zopencommunity/LuaJITport/actions/workflows/bump.yml/badge.svg)](https://github.com/zopencommunity/LuaJITport/actions/workflows/bump.yml)

# LuaJIT

LuaJIT — a Just-In-Time Compiler for Lua.

This port builds LuaJIT 2.1 for z/OS. It currently provides the **interpreter**:
the JIT compiler and the FFI are not available yet.

## What you get

- `luajit`: the LuaJIT command (Lua 5.1 language with LuaJIT extensions, `bit` library,
  bytecode with `luajit -b`).
- `libluajit-5.1.a`, the headers in `include/luajit-2.1` and `luajit.pc`, to embed LuaJIT
  in C/C++ programs (static library; there is no DLL yet).
- The `jit.*` modules in `share/luajit-2.1` (`.env` adds them to `LUA_PATH`).

Lua scripts can be ASCII/UTF-8 or EBCDIC: tagged files (for example IBM-1047) are
converted, untagged EBCDIC files are detected by zoslib. Files that `luajit` writes are
tagged ISO8859-1.

## Limitations

- No JIT compiler (`jit.status()` returns `false`, `jit.on()` raises "no JIT compiler for
  this architecture (yet)") and no FFI (`require("ffi")` fails). Lua code runs in the
  interpreter.
- Very deep nesting of C and Lua calls (more than about 1000 levels, for example a
  `string.gsub` callback that calls itself) can exhaust the initial stack. Raise it with
  `_CEE_RUNOPTS="STACK64(16M,1M,128M)"` if you need more.

## How it is built

LuaJIT does not support s390x upstream. The port uses:

- `patches/0001-s390x-support-PR631.patch`: the s390x interpreter from
  [LuaJIT PR #631](https://github.com/LuaJIT/LuaJIT/pull/631) (Linux on IBM Z).
- `patches/0002-zos-interpreter-XPLINK-glue.patch` and `patches/0003-zos-build-fixes.patch`:
  z/OS support. The interpreter keeps its own register conventions and converts at the
  boundaries to the XPLINK64 calling convention of the C code. It calls C functions
  through a table of function descriptors (the GOT that LuaJIT already has for MIPS).
  `buildvm -m hlasm` writes the interpreter as HLASM source, which is assembled with
  `as -mgoff`.

The LuaJIT sources are pinned to a commit of the v2.1 branch (`LUAJIT_COMMIT` in
`buildenv`). The version is `2.1.<commit time>`, as in LuaJIT itself (`LUAJIT_RELVER`).
To update, change both values together.

`tests/smoke.lua` is run as the check of `zopen build`.
