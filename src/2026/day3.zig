test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 30);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT_FOR_2);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 196);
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
    var result: u64 = 0;
    var col: usize = 0;
    var row: usize = 0;
    var map_list = std.ArrayList(bool).empty;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        row += 1;
        col = line.len;
        for (line) |char| {
            if (char == '#') {
                try map_list.append(gpa, true);
            } else {
                try map_list.append(gpa, false);
            }
        }
    }

    const map = try map_list.toOwnedSlice(gpa);
    defer gpa.free(map);
    //std.debug.print("size : {}x{}\n", .{ row, col });
    for (0..row) |row_index| {
        for (0..col) |col_index| {
            const index = row_index * col + col_index;
            if (!map[index]) continue;
            //std.debug.print("checking location : ({},{})\n", .{ row_index, col_index });
            var current: usize = 1;
            while (true) {
                const row_next_index = current + row_index;
                const col_next_index = current + col_index;
                if (row_next_index >= row or col_next_index >= col) {
                    break;
                }
                //std.debug.print("checking side length: {}\n", .{current});
                current += 1;
                const index_col_next = row_index * col + col_next_index;
                const index_row_next = row_next_index * col + col_index;
                const index_dia_next = row_next_index * col + col_next_index;
                if (map[index_col_next] and map[index_row_next] and map[index_dia_next]) {
                    result += 1;
                }
            }
        }
    }
    return result;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var result: u64 = 0;
    var col: usize = 0;
    var row: usize = 0;
    var map_list = std.ArrayList(bool).empty;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) continue;
        row += 1;
        col = line.len;
        for (line) |char| {
            if (char == '#') {
                try map_list.append(gpa, true);
            } else {
                try map_list.append(gpa, false);
            }
        }
    }

    const map = try map_list.toOwnedSlice(gpa);
    defer gpa.free(map);
    //std.debug.print("size : {}x{}\n", .{ row, col });
    for (0..row) |row_index| {
        for (0..col) |col_index| {
            //std.debug.print("checking location : ({},{})\n", .{ row_index, col_index });
            var current: usize = 1;
            while (true) {
                const row_next_index = current + row_index;
                const col_next_index = current + col_index;
                if (row_next_index >= row or col_next_index >= col) {
                    break;
                }
                //std.debug.print("checking side length: {}\n", .{current});
                //std.debug.print("box: [{}, {}] [{}, {}]\n", .{ row_index, col_index, row_next_index, col_next_index });
                for (0..current) |offset| {
                    const index_aa = row_index * col + col_index + offset;
                    const index_ab = (row_index + offset) * col + col_next_index;
                    const index_ba = (row_next_index - offset) * col + col_index;
                    const index_bb = row_next_index * col + col_next_index - offset;
                    if (map[index_aa] and map[index_ab] and map[index_ba] and map[index_bb]) {
                        result += 1;
                        //std.debug.print("found with offset: {}\n", .{offset});
                    }
                }
                current += 1;
            }
        }
    }
    return result;
}

pub const main = slove;

pub fn slove(init: std.process.Init) !void {
    const time_0 = std.Io.Timestamp.now(init.io, .real);
    try solve_1(init.gpa, init.io);
    const time_1 = std.Io.Timestamp.now(init.io, .real);
    try solve_2(init.gpa, init.io);
    const time_2 = std.Io.Timestamp.now(init.io, .real);
    std.log.info("slove puzzel 1 cost {} ns", .{time_0.durationTo(time_1).toNanoseconds()});
    std.log.info("slove puzzel 2 cost {} ns", .{time_1.durationTo(time_2).toNanoseconds()});
}

const EXAMPLE_INPUT =
    \\#####
    \\#####
    \\#####
    \\#####
    \\#####
;
const EXAMPLE_INPUT_FOR_2 =
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
;
const resource = "resource/2026/day3.txt";
const builtin = @import("builtin");
const std = @import("std");
