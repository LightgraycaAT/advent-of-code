test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 16);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT_FOR_2);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 16);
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
    var result: u64 = 0;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        cost_check_loop: for (1..line.len + 1) |i| {
            std.debug.print("checking cost {}\n", .{i});
            for (0..i) |j| {
                var current_index = j;
                var current_value: u8 = '?';
                while (current_index < line.len) {
                    const next_value = line[current_index];
                    if (current_value != next_value) {
                        if (current_value == '?') {
                            current_value = next_value;
                        } else {
                            if (next_value != '?') {
                                std.debug.print("{any} is not equal to {any}\n", .{ current_value, next_value });
                                continue :cost_check_loop;
                            }
                        }
                    }
                    current_index += i;
                }
            }
            std.debug.print("final cost for line {s} is {}\n", .{ line, i });
            result += i;
            break;
        }
    }
    return result;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var result: u64 = 0;
    var loong_string = std.ArrayList(u8).empty;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        try loong_string.appendSlice(gpa, line);
    }
    const line = try loong_string.toOwnedSlice(gpa);
    defer gpa.free(line);
    cost_check_loop: for (1..line.len + 1) |i| {
        std.debug.print("checking cost {}\n", .{i});
        for (0..i) |j| {
            var current_index = j;
            var current_value: u8 = '?';
            while (current_index < line.len) {
                const next_value = line[current_index];
                if (current_value != next_value) {
                    if (current_value == '?') {
                        current_value = next_value;
                    } else {
                        if (next_value != '?') {
                            //std.debug.print("{any} is not equal to {any}\n", .{ current_value, next_value });
                            continue :cost_check_loop;
                        }
                    }
                }
                current_index += i;
            }
        }
        //std.debug.print("final cost for line {s} is {}\n", .{ line, i });
        result += i;
        break;
    }
    return result;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\rgbrgbrgbr
    \\?rv
    \\o??v???y
    \\??bg?v??
    \\??b?????
    \\???
;

const EXAMPLE_INPUT_FOR_2 =
    \\rro??
    \\?g
    \\?g???
    \\??r?????
    \\??g?
    \\??
    \\yy?v?o
    \\???v
    \\b?g??
    \\?y??v?or
    \\????r?o
    \\??
    \\?????
    \\?r??v?r
;

const resource = "resource/2026/day4.txt";
const builtin = @import("builtin");
const std = @import("std");
