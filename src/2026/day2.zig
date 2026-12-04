test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 16);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 32);
}

pub fn solve_1(gpa: std.mem.Allocator, io: std.Io) !void {
    const file = try std.Io.Dir.cwd().openFile(io, resource, .{});
    defer file.close(io);

    var file_buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &file_buffer);
    const result = try solve_1_inner(gpa, &reader.interface);
    std.log.info("Puzzel 1 result:{}", .{result});
}

pub fn solve_2(gpa: std.mem.Allocator, io: std.Io) !void {
    const file = try std.Io.Dir.cwd().openFile(io, resource, .{});
    defer file.close(io);

    var file_buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &file_buffer);
    const result = try solve_2_inner(gpa, &reader.interface);
    std.log.info("Puzzel 2 result:{}", .{result});
}

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    _ = gpa;
    // roygbv
    var current_round: u64 = 0;
    // r for 0, o for 1,
    var current_relative_index: u64 = 0;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        for (line) |char| {
            const temp = get_relative_order(char);
            if (temp <= current_relative_index) {
                current_round += 1;
            }
            current_relative_index = temp;
        }
    }
    return current_relative_index + current_round * 6;
}

fn get_relative_order(a: u8) u64 {
    return switch (a) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => unreachable,
    };
}

fn get_relative_index(a: u8) usize {
    return switch (a) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => unreachable,
    };
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    _ = gpa;
    // roygbv
    // r for 0, o for 1,
    var current_relative_index: u64 = 0;
    var indexes: [6]u64 = @splat(0);
    var indexes_can_use: [6]bool = undefined;
    var total_cost: u64 = 0;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        for (line) |char| {
            const temp = get_relative_index(char);
            indexes[temp] += 1;
        }
    }
    for (indexes, 0..) |value, i| {
        if (value > 0) indexes_can_use[i] = true;
    }
    while (true) {
        var max_cost: u64 = 0;
        var target_index: usize = undefined;
        for (indexes_can_use, 0..) |value, i| {
            if (!value) continue;
            var cost: u64 = undefined;
            if (i > current_relative_index) {
                cost = i - current_relative_index;
            } else {
                cost = 6 - current_relative_index + i;
            }
            if (max_cost < cost) {
                target_index = i;
                max_cost = cost;
            }
        }

        if (max_cost == 0) {
            break;
        }

        //std.debug.print("selected index: {} {} times, first_time_cost: {}\n", .{ target_index, indexes[target_index], max_cost });

        current_relative_index = @intCast(target_index);
        indexes_can_use[target_index] = false;
        total_cost += max_cost;
        if (indexes[target_index] > 1) {
            total_cost += 6 * (indexes[target_index] - 1);
        }
    }

    return total_cost;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\rybryb
;

const resource = "resource/2026/day2.txt";
const builtin = @import("builtin");
const std = @import("std");
