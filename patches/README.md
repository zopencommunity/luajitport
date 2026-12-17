# Patches

The patches in this directory are applied in order to the LuaJIT sources (v2.1 branch) by `zopen build`. Together they add the s390x interpreter, FFI and JIT compiler, and z/OS (XPLINK64, HLASM) support.

Each patch has one of these labels:

- **Upstream**: a fix or feature that belongs in the upstream project; we want to send it there.
- **Port**: needed only for this z/OS port (zopen build, zoslib, packaging); it stays here.
- **z/OS 2.5**: needed while the port is built for z/OS 2.5 (`-mzos-target=zosv2r5`); the z/OS 3.1 headers have the missing definitions (with `-mzos-target=zosv3r1` and `_XPLATFORM_SOURCE`). Drop it when the port targets z/OS 3.1.
- **Compiler**: a workaround for IBM Open XL C/C++ 2.1 (clang 18), the compiler on our development LPAR, which has no C/C++ for Open Enterprise Languages 3 (OEL 3) yet. Check it with OEL 3 and drop it if it is no longer needed.
- **Check**: the reason is not documented or may be gone; check whether it is still needed.

| Patch | Label | What and why |
|---|---|---|
| `0001-s390x-support-PR631.patch` | Upstream | The s390x interpreter from [LuaJIT PR #631](https://github.com/LuaJIT/LuaJIT/pull/631) (Linux on IBM Z), not merged upstream yet. Drop it once LuaJIT has s390x support. |
| `0002-zos-interpreter-XPLINK-glue.patch` | Upstream | z/OS interpreter: the VM keeps the ELF-like register conventions of the s390x interpreter and converts at the C boundaries (XPLINK64 entry thunks, calls into C through function descriptors); `buildvm -m hlasm` writes the VM for `as -mgoff`. Also defines `O_CLOEXEC` in `lj_prng.c` when the headers lack it (z/OS 2.5). |
| `0003-zos-build-fixes.patch` | Upstream | `luaL_loadfilex()` opens scripts in text mode on z/OS, so tagged EBCDIC scripts are converted when read. |
| `0004-zos-faster-arithmetic-and-LE-options.patch` | Upstream | s390x interpreter: ADD/SUB/MUL/DIV/MOD stay in the VM for mixed int/double operands and int overflow instead of calling `lj_meta_arith`. `luajit` on z/OS: Language Environment options `HEAPPOOLS64(ON)` (faster `malloc()`) and a 16 MB initial `STACK64` (LE cannot extend the stack while the VM runs). |
| `0005-zos-ffi.patch` | Upstream | FFI for XPLINK64: argument slots in r1-r3 and the argument area, floating-point arguments in f0/f2/f4/f6, small float structs and complex numbers in FPRs, callbacks, `ffi.load()` of DLLs. |
| `0006-zos-jit.patch` | Upstream | The JIT compiler backend for s390x (Linux and z/OS; needs z196 or later) and `jit.dis_s390x` for `luajit -jdump`. Traces call C functions through the XPLINK64 glue. |
| `0007-zos-preserve-vector-registers.patch` | Upstream | The XPLINK64 entries into the VM (`lua_call`, `lua_pcall`, `lua_cpcall`, `lua_resume`, FFI callbacks) also save and restore VR16-VR23, which are callee-saved in XPLINK64. A Lua error unwinds to the entry and skips the epilogues of the C frames in between, so the C caller of `lua_pcall()` could continue with vector registers changed by those frames (Neovim crashed with an 0C4 in a redraw after an error in a Lua callback). DynASM has no vector instructions, so they are encoded with `.long`, which needed a fix: it called `math.floor`, but minilua has no math library. |

No patch here is a workaround for the compiler on the development LPAR. `0002` and `0003` are z/OS specific; upstream would get them together with the s390x port (after PR #631).
