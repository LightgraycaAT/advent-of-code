test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 4268);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 35332647);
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

const State = enum { waiting, parsing };
const Operator = union(enum) {
    appedn_r: u8,
    multiply: u8,
    divide: u8,
    replace_all: struct { from: u8, to: u8 },
    octal,
    remove_r,
};
const Entry = struct {
    num: u64,
    min_button_num: usize,
};

fn parse_operators(gpa: std.mem.Allocator, input: *std.Io.Reader) ![]Operator {
    var list = std.ArrayList(Operator).empty;
    while (try input.takeDelimiter('\n')) |line| {
        var current_index: usize = 0;
        var end_index: usize = undefined;
        var start_index: usize = undefined;
        blk: switch (State.waiting) {
            .waiting => {
                defer current_index += 1;
                if (current_index >= line.len) break;
                if (line[current_index] == '[') {
                    start_index = current_index + 1;
                } else if (line[current_index] == ']') {
                    end_index = current_index;
                    continue :blk .parsing;
                }
                continue :blk .waiting;
            },
            .parsing => {
                //std.debug.print("{s}\n", .{line[start_index..end_index]});
                const len = end_index - start_index;
                if (len == 1) {
                    // ignore '0' < line[start_index] < '9' check
                    try list.append(gpa, .{ .appedn_r = line[start_index] - '0' });
                } else if (len == 2) {
                    if (line[start_index] == '/') {
                        try list.append(gpa, .{ .divide = line[start_index + 1] - '0' });
                    } else if (line[start_index] == '*') {
                        try list.append(gpa, .{ .multiply = line[start_index + 1] - '0' });
                    }
                } else if (len == 3) {
                    if (std.mem.eql(u8, line[start_index..end_index], "oct")) {
                        try list.append(gpa, .octal);
                    }
                } else if (len == 4) {
                    if (std.mem.eql(u8, line[start_index..end_index], "bksp")) {
                        try list.append(gpa, .remove_r);
                    } else if (std.mem.eql(u8, line[start_index + 1 .. end_index - 1], "->")) {
                        try list.append(gpa, .{ .replace_all = .{ .from = line[start_index] - '0', .to = line[start_index + 3] - '0' } });
                    }
                }
                continue :blk .waiting;
            },
        }
    }
    const list_array = try list.toOwnedSlice(gpa);
    return list_array;
}

fn calculate(op: Operator, item: u64) u64 {
    return blk: switch (op) {
        .multiply => |num| item * @as(u64, @intCast(num)),
        .divide => |num| item / @as(u64, @intCast(num)),
        .remove_r => item / 10,
        .appedn_r => |num| item * 10 + @as(u64, @intCast(num)),
        .octal => {
            var temp = item;
            var result: u64 = 0;
            var digits: usize = 0;
            while (temp > 0) {
                digits += 1;
                const mod = temp % 8;
                result = result * 10 + mod;
                temp /= 8;
            }
            temp = result;
            result = 0;
            while (temp > 0) {
                digits -= 1;
                const mod = temp % 10;
                result = result * 10 + mod;
                temp /= 10;
            }
            while (digits > 0) {
                digits -= 1;
                result *= 10;
            }
            break :blk result;
        },
        .replace_all => |rep| {
            if (item == 0 and rep.from == 0) break :blk @as(u64, @intCast(rep.to));
            var temp = item;
            var result: u64 = 0;
            var digits: usize = 0;
            while (temp > 0) {
                digits += 1;
                const mod = temp % 10;
                if (mod == @as(u64, @intCast(rep.from))) {
                    result = result * 10 + @as(u64, @intCast(rep.to));
                } else {
                    result = result * 10 + mod;
                }
                temp /= 10;
            }
            temp = result;
            result = 0;
            while (temp > 0) {
                digits -= 1;
                const mod = temp % 10;
                result = result * 10 + mod;
                temp /= 10;
            }
            while (digits > 0) {
                digits -= 1;
                result *= 10;
            }
            break :blk result;
        },
    };
}

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var result: u64 = 0;
    const list_array = try parse_operators(gpa, input);
    defer gpa.free(list_array);
    // nums confirm not repeat and not have any num in final_nums
    var nums = std.ArrayList(u64).empty;
    defer nums.deinit(gpa);
    var final_nums = std.ArrayList(u64).empty;
    defer final_nums.deinit(gpa);
    try nums.append(gpa, 0);
    var steps: usize = 0;
    while (steps < 3) {
        steps += 1;
        //std.debug.print("start step {}\n", .{steps});
        const next_nums = try gpa.alloc(u64, nums.items.len * list_array.len);
        defer gpa.free(next_nums);
        for (nums.items, 0..) |item, i| {
            for (list_array, 0..) |op, j| {
                const index = i * list_array.len + j;
                next_nums[index] = calculate(op, item);
                //std.debug.print("can construct {} by {} -> {}\n", .{ next_nums[index], item, op });
            }
        }
        nums.clearAndFree(gpa);
        add_loop: for (next_nums) |value| {
            for (final_nums.items) |item| {
                if (value == item) {
                    continue :add_loop;
                }
            }
            for (nums.items) |item| {
                if (value == item) {
                    continue :add_loop;
                }
            }
            try nums.append(gpa, value);
            try final_nums.append(gpa, value);
        }
    }
    for (final_nums.items) |item| {
        result += item;
    }
    return result;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var result: u64 = 0;
    //var buffer: [65536 * 8]u8 = undefined;
    //var buffered_allocator = std.heap.FixedBufferAllocator.init(&buffer);
    //const buffered_gpa = buffered_allocator.allocator();
    const list_array = try parse_operators(gpa, input);
    defer gpa.free(list_array);
    var nums = std.ArrayList(u64).empty;
    defer nums.deinit(gpa);
    var final_nums = std.ArrayList(u64).empty;
    defer final_nums.deinit(gpa);
    try nums.append(gpa, 0);
    var steps: usize = 0;
    while (true) {
        var count: usize = 0;
        steps += 1;
        //std.debug.print("start step {}\n", .{steps});
        const number = nums.items.len * list_array.len;
        //std.debug.print("alloc {} u64\n", .{number});
        const next_nums = try gpa.alloc(u64, number);
        defer gpa.free(next_nums);
        for (nums.items, 0..) |item, i| {
            for (list_array, 0..) |op, j| {
                const index = i * list_array.len + j;
                const calculate_result = calculate(op, item);
                if (calculate_result >= 10000) {
                    next_nums[index] = item;
                } else {
                    next_nums[index] = calculate_result;
                    //std.debug.print("can construct {} by {} -> {}\n", .{ next_nums[index], item, op });
                }
            }
        }
        nums.clearAndFree(gpa);
        add_loop: for (next_nums) |value| {
            for (final_nums.items) |item| {
                if (value == item) {
                    continue :add_loop;
                }
            }
            for (nums.items) |item| {
                if (value == item) {
                    continue :add_loop;
                }
            }
            try nums.append(gpa, value);
            try final_nums.append(gpa, value);
            count += 1;
        }
        if (count == 0) {
            break;
        }
    }
    for (final_nums.items) |item| {
        result += item;
    }
    return result;
}

pub fn main(init: std.process.Init) !void {
    const time_0 = std.Io.Timestamp.now(init.io, .real);
    try solve_1(init.gpa, init.io);
    const time_1 = std.Io.Timestamp.now(init.io, .real);
    try solve_2(init.gpa, init.io);
    const time_2 = std.Io.Timestamp.now(init.io, .real);
    std.log.info("slove puzzel 1 cost {} ns", .{time_0.durationTo(time_1).toNanoseconds()});
    std.log.info("slove puzzel 2 cost {} ns", .{time_1.durationTo(time_2).toNanoseconds()});
}

const EXAMPLE_INPUT =
    \\[9] [*9] [/2] [1->9] [oct] [bksp]
;

const resource = "resource/2026/day5.txt";
const builtin = @import("builtin");
const std = @import("std");
