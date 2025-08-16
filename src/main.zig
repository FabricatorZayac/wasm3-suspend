const std = @import("std");
const w3 = @import("wasm3");
const coro = @import("libcoro");

const mod_bytes = @embedFile("wasm_bytes");

const kib = 1024;
const mib = 1024 * kib;

pub fn main() !void {
    const env = w3.Environment.init();
    defer env.deinit();

    const rt = env.createRuntime(16 * kib, null);
    defer rt.deinit();
    errdefer rt.printError();

    const mod = try env.parseModule(mod_bytes);
    rt.loadModule(mod) catch |e| {
        mod.deinit();
        return e;
    };

    try mod.linkWasi();

    //

    const suspendable = struct {
        fn l(rtime: w3.Runtime) !void {
            const fun = try rtime.findFunction("suspendable");
            return fun.call(void, .{});
        }
    }.l;

    const FrameType = coro.FrameT(suspendable, .{});

    try mod.linkLibrary("coro", struct {
        pub fn xsuspend() void {
            FrameType.xyield({});
        }
    }, {});

    coro.initEnv(.{
        .stack_allocator = std.heap.page_allocator,
        .default_stack_size = 8 * kib,
    });
    const stack_info = try coro.getStack(null);
    const frame = try FrameType.init(.{ rt }, stack_info.stack, stack_info.owned);
    defer frame.deinit();

    frame.xnextStart();
    frame.xnext({});
    try frame.xnextEnd({});
}
