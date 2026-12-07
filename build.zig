const puzzels = [_]Aoc{
    .puzzel(2026, &[_]usize{ 1, 2, 3, 4, 5, 6, 7 }),
};

const EDITOR_DEBUG = false;

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const global_check = b.step("check", "zls util");
    const run_all = b.step("run-all", "run all for fun");
    for (puzzels) |puzzel| {
        for (puzzel.days) |day| {
            const steps = try process(b, target, optimize, puzzel.year, day);
            global_check.dependOn(steps.@"0");
            run_all.dependOn(steps.@"1");
        }
    }
}

fn process(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.Optimize, year: usize, day: usize) !struct { *std.Build.Step, *std.Build.Step } {
    const gpa = b.allocator;
    const relative_path = try gpa.print("src/{}/day{}.zig", .{ year, day });
    const name = try gpa.print("{}-day-{}", .{ year, day });
    const comment = try gpa.print("advent of code {}-day-{}", .{ year, day });

    const path = b.path(relative_path);
    const util = b.createModule(.{
        .root_source_file = b.path("src/algorithm/root.zig"),
        .target = target,
        .optimize = optimize,
    });
    const exe_mod = b.createModule(.{
        .root_source_file = path,
        .target = target,
        .optimize = optimize,
        .imports = &.{.{
            .name = "utils",
            .module = util,
        }},
    });

    const exe = b.addExecutable(.{
        .name = name,
        .root_module = exe_mod,
        .use_llvm = EDITOR_DEBUG,
        .use_lld = EDITOR_DEBUG,
    });

    const check_step = b.addExecutable(.{
        .name = name,
        .root_module = exe_mod,
    });

    if (target.result.os.tag == .windows) {
        exe.subsystem = .windows;
    }

    b.installArtifact(exe);

    const run_step = b.step(name, comment);

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();

    return .{ &check_step.step, run_step };
}

const Aoc = struct {
    year: usize,
    days: []const usize,

    fn puzzel(year: usize, days: []const usize) Self {
        return .{ .year = year, .days = days };
    }

    const Self = @This();
};

const builtin = @import("builtin");
const std = @import("std");
