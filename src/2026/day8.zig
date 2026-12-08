test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 0);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 0);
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
    const lines = try input.allocRemaining(gpa, .unlimited);
    defer gpa.free(lines);
    var list = std.ArrayList(u8).empty;
    defer list.deinit(gpa);
    var lines_spliter = std.mem.splitAny(u8, lines, "\n");
    const seed = lines_spliter.next().?[6..];
    const start = try std.fmt.parseInt(usize, lines_spliter.next().?[16..], 10);
    const length = try std.fmt.parseInt(usize, lines_spliter.next().?[17..], 10);
    std.debug.print("seed:{s}\nstart:{}\nlength{}\n", .{ seed, start, length });
    try list.appendSlice(gpa, seed);
    var step: usize = 1;
    const target_length = start + length;
    var current_length = seed.len;
    while (current_length < target_length) {
        for (0..step) |i| {
            const index = (step - 1) * 2 - i;
            try list.append(gpa, list.items[index]);
        }
        current_length += step;
        step += 1;
        std.debug.print("\n", .{});
        for (list.items) |value| {
            std.debug.print("{}", .{value - 'a'});
        }
        std.debug.print("\n", .{});
    }
    const ll_seed = try list.toOwnedSlice(gpa);
    defer gpa.free(ll_seed);
    std.debug.print("{s}", .{ll_seed[start - 1 .. start + length - 1]});
    return 0;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const lines = try input.allocRemaining(gpa, .unlimited);
    defer gpa.free(lines);
    var lines_spliter = std.mem.splitAny(u8, lines, "\n");
    const seed = lines_spliter.next().?[6..];
    const start = try std.fmt.parseInt(usize, lines_spliter.next().?[16..], 10);
    const length = try std.fmt.parseInt(usize, lines_spliter.next().?[17..], 10);
    std.debug.print("seed:{s}\nstart:{}\nlength{}\n", .{ seed, start, length });
    var list = try std.ArrayList(u8).initCapacity(gpa, length);
    defer list.deinit(gpa);
    //try list.appendSlice(gpa, seed);
    for (0..length) |i| {
        // use 0 started style
        const index = 100000000000000 + start - 1 + i;
        const ref = get_original_index(seed.len, index);
        try list.append(gpa, seed[ref]);
        //std.debug.print("{} is from {}\n", .{ index, ref });
    }
    const result = try list.toOwnedSlice(gpa);
    defer gpa.free(result);
    std.debug.print("{s}\n", .{result});
    return 0;
}

fn get_original_index(length: usize, index: usize) usize {
    if (index < length) {
        return index;
    }
    // for a generated string
    // the N-th step (start for 1) will append N char to list
    // so the N-th step add a sub list with indexes from length + (N-1)*N/2 to length + (N+1)*N/2 - 1(aka[length + (N-1)*N/2..length + (N+1)*N/2])
    // sqrt(index*2) has two cases : N, N-1
    const freindly_index = index - length;
    var step_guessed: usize = @intCast(std.math.sqrt(freindly_index * 2));
    var total_check: usize = undefined;
    if (step_guessed % 2 == 0) {
        total_check = (step_guessed / 2) * (step_guessed + 1);
    } else {
        total_check = ((step_guessed + 1) / 2) * step_guessed;
    }
    if (total_check <= freindly_index) {
        // then it is N
        step_guessed += 1;
        total_check += step_guessed;
    }
    const end_friendly_index = total_check;
    //std.debug.print("{},{},{}", .{end_friendly_index});
    const relative = end_friendly_index - 1 - freindly_index;
    // then
    const ref = relative + step_guessed - 1;
    return get_original_index(length, ref);
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\Seed: abcde
    \\Password start: 60
    \\Password length: 8
;

const resource = "resource/2026/day8.txt";
const builtin = @import("builtin");
const std = @import("std");
