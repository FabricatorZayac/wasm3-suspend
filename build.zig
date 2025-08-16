const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const wasm_bin = b.addExecutable(.{
        .name = "wasm_bin",
        .root_source_file = b.path("src/wasm_src.zig"),
        .target = b.resolveTargetQuery(.{ .cpu_arch = .wasm32, .os_tag = .wasi }),
        .optimize = .ReleaseSmall,
    });
    wasm_bin.entry = .disabled;
    wasm_bin.root_module.export_symbol_names = &.{
        "suspendable",
    };
    b.installArtifact(wasm_bin);

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const wasm3 = b.dependency("zig_wasm3", .{});
    exe_mod.addImport("wasm3", wasm3.module("wasm3"));

    const zigcoro = b.dependency("zigcoro", .{});
    exe_mod.addImport("libcoro", zigcoro.module("libcoro"));

    exe_mod.addAnonymousImport("wasm_bytes", .{
        .root_source_file = wasm_bin.getEmittedBin(),
    });

    const exe = b.addExecutable(.{
        .name = "wasm3_suspend",
        .root_module = exe_mod,
    });
    exe.linkLibC();
    exe.linkLibrary(wasm3.artifact("zig-wasm3"));
    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);

    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);
}
