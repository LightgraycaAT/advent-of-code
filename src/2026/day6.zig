test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 6);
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

pub fn LinkInfo(linked: usize) type {
    return struct {
        num: u32,
        linked: [linked]u32,
    };
}
const CornorInfo = LinkInfo(2);
const EdgeInfo = LinkInfo(3);
const InnerInfo = LinkInfo(4);

const Links = struct {
    inner: [4]u32 = @splat(0),
    current: usize = 0,
    placed: bool = false,
    pub fn append(self: Self, num: u32) Self {
        var result = self;
        result.inner[result.current] = num;
        result.current += 1;
        return result;
    }
    pub fn remove(self: Self, num: u32) Self {
        var result: Self = .{};
        for (self.inner) |value| {
            if (value != num and value != 0) {
                result.inner[result.current] = value;
                result.current += 1;
            }
        }
        return result;
    }
    const Self = @This();
};

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var map = std.AutoHashMap(u32, Links).init(gpa);
    defer map.deinit();
    while (try input.takeDelimiter('\n')) |line| {
        var line_iter = std.mem.splitAny(u8, line, "-");
        const num: u32 = try std.fmt.parseInt(u32, line_iter.next().?, 10);
        var entry: Links = undefined;
        if (map.get(num)) |links| {
            entry = links;
        } else {
            entry = .{};
        }

        var link_iter = std.mem.splitAny(u8, line_iter.next().?, ",");
        while (link_iter.next()) |buffer| {
            const linked_num = try std.fmt.parseInt(u32, buffer, 10);
            var entry_2: Links = undefined;
            if (map.get(linked_num)) |links| {
                entry_2 = links;
            } else {
                entry_2 = .{};
            }
            entry = entry.append(linked_num);
            entry_2 = entry_2.append(num);
            try map.put(linked_num, entry_2);
        }
        try map.put(num, entry);
    }
    while (map.count() > 1) {
        //std.debug.print("current count: {}\n", .{map.count()});
        var marked_del = std.ArrayList(u32).empty;
        defer marked_del.deinit(gpa);
        var remove_iter = map.iterator();
        //std.debug.print("mark del this tims:  ", .{});
        while (remove_iter.next()) |next| {
            //std.debug.print("checking entry: num: {}, links: {any}\n", .{ next.key_ptr.*, next.value_ptr.current });
            if (next.value_ptr.current <= 2) {
                try marked_del.append(gpa, next.key_ptr.*);
                //std.debug.print("{}  ", .{next.key_ptr.*});
            }
        }
        //std.debug.print("\n", .{});
        for (marked_del.items) |value_to_del| {
            const links = map.get(value_to_del).?;
            for (links.inner) |value| {
                if (value == 0) break;
                var linked_links = map.get(value).?;
                linked_links = linked_links.remove(value_to_del);
                try map.put(value, linked_links);
            }
            _ = map.remove(value_to_del);
        }
    }
    var iter = map.iterator();
    while (iter.next()) |next| {
        return @as(u64, @intCast(next.key_ptr.*));
    }
    unreachable;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var map = std.AutoHashMap(u32, Links).init(gpa);
    defer map.deinit();
    while (try input.takeDelimiter('\n')) |line| {
        var line_iter = std.mem.splitAny(u8, line, "-");
        const num: u32 = try std.fmt.parseInt(u32, line_iter.next().?, 10);
        var entry: Links = undefined;
        if (map.get(num)) |links| {
            entry = links;
        } else {
            entry = .{};
        }

        var link_iter = std.mem.splitAny(u8, line_iter.next().?, ",");
        while (link_iter.next()) |buffer| {
            const linked_num = try std.fmt.parseInt(u32, buffer, 10);
            var entry_2: Links = undefined;
            if (map.get(linked_num)) |links| {
                entry_2 = links;
            } else {
                entry_2 = .{};
            }
            entry = entry.append(linked_num);
            entry_2 = entry_2.append(num);
            try map.put(linked_num, entry_2);
        }
        try map.put(num, entry);
    }
    var iter = map.iterator();
    // make a choice about the first two element to fully determiend a grid
    var first: u32 = undefined;
    while (iter.next()) |next| {
        if (next.value_ptr.current == 2) {
            first = next.key_ptr.*;
            break;
        }
    }
    const second = map.get(first).?.inner[0];
    const size = map.count();
    const side: u32 = std.math.sqrt(size);
    var grid_from_cornor = try gpa.alloc(u32, size);
    defer gpa.free(grid_from_cornor);
    for (grid_from_cornor) |*value| {
        // zero for not determined
        value.* = 0;
    }
    grid_from_cornor[0] = first;
    grid_from_cornor[1] = second;
    try remove_link(&map, first, second);
    var determined: u32 = 2;
    while (determined != size) {
        grid_loop: for (grid_from_cornor, 0..) |grid_ele, index| {
            if (grid_ele != 0) {
                // tranverse gird, and find ele with only one link then put tthe linked num in grid and cut link
                const links_a = map.get(grid_ele).?;
                if (links_a.current == 1) {
                    const single_linked = links_a.inner[0];
                    // it's possibel that this link is already determined for both the teo cases
                    if (get_avaliable_index(grid_from_cornor, index, side)) |why| {
                        //std.debug.print("set {} to {} case 1, {}\n", .{ why, single_linked, determined + 1 });
                        grid_from_cornor[why] = single_linked;
                        determined += 1;
                    }
                    try remove_link(&map, single_linked, grid_ele);
                    continue :grid_loop;
                }
            } else {
                // check if a zero slot have two none zone slot nearby then determine the slot
                if (get_first_two_full_value(grid_from_cornor, index, side)) |values| {
                    const link_1 = map.get(values[0]).?;
                    const link_2 = map.get(values[1]).?;
                    for (link_1.inner) |value_1| {
                        for (link_2.inner) |value_2| {
                            if (value_1 == value_2 and value_1 != 0) {
                                var found = false;
                                check_exist: for (grid_from_cornor) |grid_ele_2| {
                                    if (grid_ele_2 == value_1) {
                                        found = true;
                                        break :check_exist;
                                    }
                                }
                                try remove_link(&map, values[0], value_1);
                                try remove_link(&map, values[1], value_1);
                                if (!found) {
                                    //std.debug.print("set {} to {} case 2, {}\n", .{ index, value_1, determined + 1 });
                                    grid_from_cornor[index] = value_1;
                                    determined += 1;
                                }
                                try remove_link(&map, values[0], value_1);
                                try remove_link(&map, values[1], value_1);
                                continue :grid_loop;
                            }
                        }
                    }
                }
            }
        }
    }
    // get our coord
    var index_of_1: Coord = undefined;
    var index_of_2: Coord = undefined;
    var index_of_3: Coord = undefined;
    var index_of_2026: Coord = undefined;
    for (0..side) |x| {
        for (0..side) |y| {
            const index = x + y * side;
            const value = grid_from_cornor[index];
            if (value == 1) {
                index_of_1 = .init(x, y);
            }
            if (value == 2) {
                index_of_2 = .init(x, y);
            }
            if (value == 3) {
                index_of_3 = .init(x, y);
            }
            if (value == 2026) {
                index_of_2026 = .init(x, y);
            }
        }
    }
    const desired_index_of_1: Coord = .{
        .x = 47,
        .y = 30,
    };
    const desired_index_of_2: Coord = .{
        .x = 29,
        .y = 59,
    };
    const desired_index_of_3: Coord = .{
        .x = 56,
        .y = 35,
    };
    const desired_relative_2_1 = desired_index_of_2.minus(desired_index_of_1);
    const desired_relative_3_1 = desired_index_of_3.minus(desired_index_of_1);

    const relative_2_1 = index_of_2.minus(index_of_1);
    const relative_3_1 = index_of_3.minus(index_of_1);
    const relative_2026_1 = index_of_2026.minus(index_of_1);

    var desired_relative_2026_1: Coord = undefined;
    // 8 cases totally, just use the first one that fit the two releative vectors
    for (0..8) |bits| {
        const result_2 = transform(relative_2_1, bits);
        const result_3 = transform(relative_3_1, bits);
        if (result_2.equal(desired_relative_2_1) and result_3.equal(desired_relative_3_1)) {
            desired_relative_2026_1 = transform(relative_2026_1, bits);
            break;
        }
    }
    const desired_index_of_2026: Coord = desired_relative_2026_1.add(desired_index_of_1);
    std.log.info("Puzzel 2 coord:{},{}\n", .{ desired_index_of_2026.x, desired_index_of_2026.y });
    return 0;
}
const Coord = struct {
    x: i32,
    y: i32,
    pub fn init(x: anytype, y: anytype) Self {
        return .{
            .x = @as(i32, @intCast(x)),
            .y = @as(i32, @intCast(y)),
        };
    }
    pub fn minus(self: Self, other: Self) Self {
        return .{
            .x = self.x - other.x,
            .y = self.y - other.y,
        };
    }
    pub fn equal(self: Self, other: Self) bool {
        return self.x == other.x and self.y == other.y;
    }
    pub fn add(self: Self, other: Self) Self {
        return .{
            .x = other.x + self.x,
            .y = other.y + self.y,
        };
    }

    const Self = @This();
};
fn transform(previous: Coord, bit: usize) Coord {
    var result = previous;
    if (bit & 1 != 0) {
        result = .{ .x = previous.y, .y = previous.x };
    }
    if (bit & 2 != 0) {
        result.x *= -1;
    }
    if (bit & 4 != 0) {
        result.y *= -1;
    }
    return result;
}
fn get_first_two_full_value(grid: []const u32, index: usize, size: usize) ?[2]u32 {
    var result: [2]u32 = @splat(0);
    var current: usize = 0;
    const x = index % size;
    const y = index / size;
    if (x > 0 and grid[index - 1] != 0) {
        result[current] = grid[index - 1];
        current += 1;
    }
    if (x < size - 1 and grid[index + 1] != 0) {
        result[current] = grid[index + 1];
        current += 1;
        if (current == 2) {
            return result;
        }
    }
    if (y > 0 and grid[index - size] != 0) {
        result[current] = grid[index - size];
        current += 1;
        if (current == 2) {
            return result;
        }
    }
    if (y < size - 1 and grid[index + size] != 0) {
        result[current] = grid[index + size];
        current += 1;
        if (current == 2) {
            return result;
        }
    }
    return null;
}
fn get_avaliable_index(grid: []const u32, index: usize, size: usize) ?usize {
    //std.debug.print("{}:grid{any}\n", .{ index, grid });
    const x = index % size;
    const y = index / size;
    if (x > 0 and grid[index - 1] == 0) {
        return index - 1;
    }
    if (x < size - 1 and grid[index + 1] == 0) {
        return index + 1;
    }
    if (y > 0 and grid[index - size] == 0) {
        return index - size;
    }
    if (y < size - 1 and grid[index + size] == 0) {
        return index + size;
    }
    return null;
}
pub fn remove_link(map: *std.AutoHashMap(u32, Links), a: u32, b: u32) !void {
    const links_a = map.get(a).?;
    try map.put(a, links_a.remove(b));
    const links_b = map.get(b).?;
    try map.put(b, links_b.remove(a));
    //var iter_1 = map.iterator();
    //while (iter_1.next()) |next| {
    //    std.debug.print("now entry: num: {}, links: {any}\n", .{ next.key_ptr.*, next.value_ptr.inner });
    //}
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\7-8
    \\6-9,8
    \\1-4,6
    \\5-7,6,2
    \\9-2,4
    \\3-1
    \\8-3
;

const resource = "resource/2026/day6.txt";
const builtin = @import("builtin");
const std = @import("std");
