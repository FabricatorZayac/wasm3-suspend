const std = @import("std");

extern "coro" fn xsuspend() void;

export fn suspendable() void {
    std.debug.print("started suspendable\n", .{});
    xsuspend();
    std.debug.print("resumed suspendable once\n", .{});
    xsuspend();
    std.debug.print("resumed suspendable twice\n", .{});
}
