-- Smoke test for the z/OS LuaJIT port. Prints one line per
-- check: "OK   <name>" or "FAIL <name>", then "done".
local function check(name, ok) print((ok and "OK   " or "FAIL ")..name) end
check("arith", 7*6 == 42 and 2^10 == 1024 and 7 % 3 == 1 and 7.5 % 2 == 1.5)
-- Arithmetic in the interpreter: int and double operands, int overflow, mod
-- signs. Variables (not literals), so the parser does not fold constants.
local function id(x) return x end
local i7, im7, i3, d5, imax, imin = id(7), id(-7), id(3), id(0.5), id(2147483647), id(-2147483648)
check("arith mixed", i7 + d5 == 7.5 and d5 - i7 == -6.5 and i7 * d5 == 3.5 and i7 / id(2) == 3.5)
check("arith overflow", imax + 1 == 2147483648 and imin - 1 == -2147483649 and imax * 2 == 4294967294)
check("arith mod", i7 % i3 == 1 and im7 % i3 == 2 and i7 % -i3 == -2 and im7 % -i3 == -1
  and imin % id(-1) == 0 and id(7.5) % 2 == 1.5 and id(-7.5) % 2 == 0.5)
local z = i7 % id(0) check("arith mod 0", z ~= z)
check("arith string coercion", "10" % i3 == 1 and i7 + " 3 " == 10)
check("string", ("hello"):upper() == "HELLO" and #"abc" == 3 and ("a,b"):find(",") == 2)
check("concat", "a".."b"..1 .."c" == "ab1c")
check("format", string.format("%5.2f|%d|%s", 3.14159, 42, "x") == " 3.14|42|x")
local t = {} for i=1,1000 do t[i]=i*i end
check("table", #t == 1000 and t[500] == 250000)
local h = {} for i=1,1000 do h["k"..i]=i end
local n=0 for k,v in pairs(h) do n=n+v end
check("hash+pairs", n == 500500)
local mt = {__add=function(a,b) return a.v+b.v end, __index=function(t,k) return k.."!" end,
  __eq=function() return true end, __lt=function(a,b) return a.v<b.v end, __concat=function(a,b) return "cc" end,
  __len=function() return 99 end, __call=function(self, x) return x*2 end}
local a, b = setmetatable({v=1}, mt), setmetatable({v=2}, mt)
check("meta add/index", a+b == 3 and a.foo == "foo!")
check("meta eq/lt", a == b and a < b and not (b < a))
check("meta concat/call", a..b == "cc" and a(21) == 42)
check("pcall error", select(2, pcall(error, "boom")) == "boom")
check("pcall error obj", select(2, pcall(function() error({x=1}) end)).x == 1)
check("runtime error", not pcall(function() return nil + 1 end))
check("xpcall", select(2, xpcall(function() error("e") end, function(m) return "h:"..m end)):match("^h:") ~= nil)
local co = coroutine.create(function(x, y) local z = coroutine.yield(x+y); return z*2 end)
local _, r1 = coroutine.resume(co, 1, 2); local _, r2 = coroutine.resume(co, 10)
check("coroutine", r1 == 3 and r2 == 20 and coroutine.status(co) == "dead")
local gen = coroutine.wrap(function() for i=1,3 do coroutine.yield(i) end end)
check("coroutine.wrap", gen()+gen()+gen() == 6)
check("coroutine error", not coroutine.resume(coroutine.create(function() error("x") end)))
check("math", math.floor(3.7) == 3 and math.ceil(3.2) == 4 and math.abs(math.sin(0)) < 1e-12 and math.sqrt(16) == 4)
check("math2", math.pow and math.pow(2,8)==256 or 2^8==256)
check("ldexp/frexp/modf", math.ldexp(1, 4) == 16 and select(2, math.frexp(8)) == 4 and select(2, math.modf(3.25)) == 0.25)
check("fmod/atan2/log", math.fmod(7, 3) == 1 and math.abs(math.atan2(1,1) - math.pi/4) < 1e-12 and math.log(1) == 0)
check("tostring/tonumber", tostring(1.5) == "1.5" and tonumber("0x10") == 16 and tonumber("  12  ") == 12)
local function fib(n) if n < 2 then return n end return fib(n-1)+fib(n-2) end
check("recursion", fib(20) == 6765)
local function deep(n) if n == 0 then return 0 end return 1 + deep(n-1) end
check("deep stack", deep(10000) == 10000)
check("stack overflow caught", not pcall(function() local function f() return 1+f() end return f() end))
local function va(...) return select('#', ...), ... end
check("varargs", va(1,nil,3) == 3)
check("string.rep/sub/gsub", ("ab"):rep(3) == "ababab" and ("hello"):sub(2,3) == "el" and ("aaa"):gsub("a","b") == "bbb")
check("table.sort/concat", (function() local x={5,3,1,4,2}; table.sort(x); return table.concat(x,",") end)() == "1,2,3,4,5")
check("table.sort cmp", (function() local x={5,3,1}; table.sort(x, function(a,b) return a>b end); return table.concat(x) end)() == "531")
collectgarbage(); collectgarbage("collect")
local before = collectgarbage("count")
for i=1,100000 do local _ = {i} end
collectgarbage()
check("gc", collectgarbage("count") < before + 1000)
check("closures/upvalues", (function() local c=0; local function inc() c=c+1; return c end; inc(); inc(); return inc() end)() == 3)
check("bit", bit.band(0xff, 0x0f) == 15 and bit.lshift(1, 4) == 16 and bit.tohex(255) == "000000ff")
check("load", load("return 1+2")() == 3 and loadstring("return ...")(5) == 5)
check("string.byte/char", string.byte("A") == 65 and string.char(72, 105) == "Hi")
check("os/io basics", type(os.time()) == "number" and io.write("") ~= nil)
-- hooks: call/return/line/count
local ev = {call=0, ["return"]=0, line=0, count=0, ["tail return"]=0}
local function f(x) return x + 1 end
debug.sethook(function(e) ev[e] = (ev[e] or 0) + 1 end, "crl", 0)
for i = 1, 10 do f(i) end
debug.sethook()
check("hook call/return/line", ev.call >= 10 and ev["return"] >= 10 and ev.line >= 10)
-- Count hooks are not called from compiled code (as on all platforms).
local cnt = 0
local function counted() local s = 0 for i = 1, 100000 do s = s + i end return s end
if jit then jit.off(counted, true) end
debug.sethook(function() cnt = cnt + 1 end, "", 100)
counted()
debug.sethook()
check("hook count", cnt > 100)
-- error raised inside a hook
local ok, err = pcall(function()
  debug.sethook(function() debug.sethook(); error("from hook") end, "l")
  local a = 1
  return a
end)
debug.sethook()
check("error in hook", not ok and tostring(err):match("from hook") ~= nil)
-- C <-> VM nesting through gsub callbacks
local depth = 0
local function rec(str) depth = depth + 1; if depth >= 150 then return "y" end; return (str:gsub(".", rec)) end
check("C/VM nesting", rec("x") == "y" and depth == 150)
-- many nested pcall/C frames, then normal operation continues
local function nest(n) if n == 0 then error("deep", 0) end local _, e = pcall(nest, n-1); error(e, 0) end
local okn, en = pcall(nest, 150)
check("nested pcall", not okn and en == "deep")
local okc, n = pcall(function() local t = {} for i=1,150 do t[i]=function(...) return select('#', ...) end end; return t[150](1,2,3) end)
check("after overflow", okc and n == 3)
-- table.sort comparator erroring (C -> VM -> error through C frame)
check("error through sort", not pcall(table.sort, {3,2,1}, function() error("cmp") end))
-- string.dump / load roundtrip
check("dump/load", load(string.dump(function(a) return a * 3 end))(14) == 42)
-- coroutine yield across pcall
local co = coroutine.wrap(function() local ok, v = pcall(function() return coroutine.yield(1) + 1 end); return v end)
check("yield across pcall", co() == 1 and co(41) == 42)
-- FFI
local ffi = require("ffi")
ffi.cdef[[
typedef struct { int a; double b; } smoke_s;
size_t strlen(const char *);
int snprintf(char *, size_t, const char *, ...);
double strtod(const char *, char **);
void qsort(void *, size_t, size_t, int (*)(const void *, const void *));
]]
local s = ffi.new("smoke_s", 3, 2.5)
check("ffi cdata", s.a == 3 and s.b == 2.5 and ffi.sizeof("smoke_s") == 16 and tostring(2LL^40) == "1099511627776LL")
check("ffi call", ffi.C.strlen("hello") == 5 and ffi.C.strtod("3.25", nil) == 3.25)
local buf = ffi.new("char[64]")
local nb = ffi.C.snprintf(buf, 64, "%d|%s|%.2f", ffi.new("int", 42), "x", 2.5)
check("ffi varargs", nb == 9 and ffi.string(buf) == "42|x|2.50")
local arr = ffi.new("int[6]", 5, 3, 9, 1, 7, 2)
ffi.C.qsort(arr, 6, 4, function(x, y)
  local p, q = ffi.cast("const int *", x)[0], ffi.cast("const int *", y)[0]
  return p < q and -1 or (p > q and 1 or 0)
end)
check("ffi callback", arr[0] == 1 and arr[2] == 3 and arr[5] == 9)
-- JIT compiler: hot loops are compiled to traces; results must match.
check("jit on", jit.status() == true)
local function hot(f, ...) local r for _ = 1, 3 do r = f(...) end return r end
check("jit int loop", hot(function() local s = 0 for i = 1, 100000 do s = s + i % 7 end return s end) == 300000)
check("jit float loop", hot(function() local s = 0 for i = 1, 10000 do s = s + i * 0.5 end return s end) == 25002500)
check("jit table loop", hot(function()
  local t = {} for i = 1, 1000 do t[i] = i * 2 end
  local s = 0 for i = 1, #t do s = s + t[i] end return s end) == 1001000)
check("jit pairs", hot(function()
  local h = { a = 1, b = 2, c = 3, 10, 20 } local s = 0
  for _ = 1, 200 do for k, v in pairs(h) do s = s + v end end return s end) == 7200)
check("jit strings", hot(function()
  local n = 0 for i = 1, 500 do n = n + #(tostring(i) .. "x"):upper() end return n end) == 1892)
check("jit math calls", hot(function()
  local s = 0 for i = 1, 1000 do s = s + math.ldexp(i, 2) + math.floor(math.sqrt(i)) end return s end) == 2022615)
check("jit ffi", hot(function()
  local a = ffi.new("int[100]") for i = 0, 99 do a[i] = i end
  local s = 0 for i = 0, 99 do s = s + a[i] end return s end) == 4950)
check("jit traces", require("jit.util").traceinfo(1) ~= nil)
check("jit neg/u64", hot(function()
  local s, u = 0, ffi.new("uint64_t[1]")
  for i = 1, 300 do s = s + (-(i % 17)) u[0] = 2^63 + i * 4096 end
  return s == -2378 and u[0] == 9223372036856004608ULL end))
ffi.cdef[[ size_t strlen(const char *); ]]
local strlenp = ffi.cast("size_t (*)(const char *)", ffi.C.strlen)
check("jit ffi calls", hot(function()
  local s, strs = 0, { "a", "abc", "abcdefgh" }
  for i = 1, 300 do s = s + tonumber(ffi.C.strlen(strs[i % 3 + 1])) + tonumber(strlenp("xy")) end
  return s == 1800 end))
check("jit ffi vararg", hot(function()
  local buf, n = ffi.new("char[32]"), 0
  for i = 1, 300 do n = n + ffi.C.snprintf(buf, 32, "%.2f|%d", i * 0.5, ffi.cast("int", i)) end
  return n == 2674 and ffi.string(buf) == "150.00|300" end))
check("profiler", (function()
  local prof, n = require("jit.profile"), 0
  prof.start("i1", function() n = n + 1 end)
  local t, x = os.clock(), 0 while os.clock() - t < 0.3 do x = x + 1 end
  prof.stop() return n > 0 end)())
print("done")
