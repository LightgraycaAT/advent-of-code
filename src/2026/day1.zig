test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 186276);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    try std.testing.expectEqual(result, 193050);
}

pub fn solve_1(gpa: std.mem.Allocator, io: std.Io) !void {
    const file = try std.Io.Dir.cwd().openFile(io, "resource/2026/day1.txt", .{});
    defer file.close(io);

    var file_buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &file_buffer);
    const result = try solve_1_inner(gpa, &reader.interface);
    std.log.info("Puzzel 1 result:{}", .{result});
}

pub fn solve_2(gpa: std.mem.Allocator, io: std.Io) !void {
    const file = try std.Io.Dir.cwd().openFile(io, "resource/2026/day1.txt", .{});
    defer file.close(io);

    var file_buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &file_buffer);
    const result = try solve_2_inner(gpa, &reader.interface);
    std.log.info("Puzzel 2 result:{}", .{result});
}

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const Entry = struct {
        num: u64,
        freq: usize = 0,

        fn more_than(context: void, a: Self, b: Self) bool {
            _ = context;
            return a.freq > b.freq;
        }

        const Self = @This();
    };
    var map = std.ArrayList(Entry).empty;
    while (try input.takeDelimiter('\n')) |line| {
        const num = std.fmt.parseInt(u64, line, 10) catch continue;
        var found = false;
        for (map.items) |*entry| {
            if (entry.num == num) {
                entry.freq += 1;
                found = true;
                break;
            }
        }
        if (!found) {
            try map.append(gpa, .{ .num = num, .freq = 1 });
        }
    }
    const owned_map = try map.toOwnedSlice(gpa);
    defer gpa.free(owned_map);

    std.sort.pdq(Entry, owned_map, {}, Entry.more_than);
    return owned_map[0].num * owned_map[1].num * owned_map[2].num;
}

// the same as solve_1_inner except the sort function
fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const Entry = struct {
        num: u64,
        freq: usize = 0,

        fn less_than(context: void, a: Self, b: Self) bool {
            _ = context;
            return a.freq < b.freq;
        }

        const Self = @This();
    };
    var map = std.ArrayList(Entry).empty;
    while (try input.takeDelimiter('\n')) |line| {
        const num = std.fmt.parseInt(u64, line, 10) catch continue;
        var found = false;
        for (map.items) |*entry| {
            if (entry.num == num) {
                entry.freq += 1;
                found = true;
                break;
            }
        }
        if (!found) {
            try map.append(gpa, .{ .num = num, .freq = 1 });
        }
    }
    const owned_map = try map.toOwnedSlice(gpa);
    defer gpa.free(owned_map);

    std.sort.pdq(Entry, owned_map, {}, Entry.less_than);
    return owned_map[0].num * owned_map[1].num * owned_map[2].num;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

const std = @import("std");
