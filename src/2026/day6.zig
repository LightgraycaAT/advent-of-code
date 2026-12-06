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

const Links = struct {
    inner: [4]u32 = @splat(0),
    current: usize = 0,
    pub fn append(self: Self, num: u32) Self {
        var result = self;
        result.inner[result.current] = num;
        result.current += 1;
        return result;
    }
    const Self = @This();
};

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var map = try parse(gpa, input);
    defer map.deinit();

    var first: u32 = undefined;
    {
        var iter = map.iterator();
        while (iter.next()) |next| {
            if (next.value_ptr.current == 2) {
                first = next.key_ptr.*;
                break;
            }
        }
    }
    const size = map.count();
    const side_size = std.math.sqrt(size);
    var dist_a = try bfs(gpa, &map, first, size);
    defer dist_a.deinit();
    var second: u32 = undefined;
    {
        var iter = map.iterator();
        while (iter.next()) |next| {
            if (dist_a.get(next.key_ptr.*)) |dist| {
                if (dist == side_size - 1 and next.value_ptr.current == 2) {
                    second = next.key_ptr.*;
                    break;
                }
            }
        }
    }
    var dist_b = try bfs(gpa, &map, second, size);
    defer dist_b.deinit();

    var iter = dist_a.keyIterator();
    while (iter.next()) |next| {
        if (dist_a.get(next.*).? == side_size / 2 and dist_b.get(next.*).? == side_size / 2) {
            return @intCast(next.*);
        }
    }
    unreachable;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var map = try parse(gpa, input);
    defer map.deinit();

    var first: u32 = undefined;
    {
        var iter = map.iterator();
        while (iter.next()) |next| {
            if (next.value_ptr.current == 2) {
                first = next.key_ptr.*;
                break;
            }
        }
    }
    const size = map.count();
    const side_size = std.math.sqrt(size);
    var dist_a = try bfs(gpa, &map, first, size);
    defer dist_a.deinit();
    var second: u32 = undefined;
    {
        var iter = map.iterator();
        while (iter.next()) |next| {
            if (dist_a.get(next.key_ptr.*)) |dist| {
                if (dist == side_size - 1 and next.value_ptr.current == 2) {
                    second = next.key_ptr.*;
                    break;
                }
            }
        }
    }
    var dist_b = try bfs(gpa, &map, second, size);
    defer dist_b.deinit();
    // assuming (first => 0,0) and (second => 20, 20)
    // get our coord

    const index_of_1: Coord = get_coord(dist_a.get(1).?, dist_b.get(1).?, side_size);
    const index_of_2: Coord = get_coord(dist_a.get(2).?, dist_b.get(2).?, side_size);
    const index_of_3: Coord = get_coord(dist_a.get(3).?, dist_b.get(3).?, side_size);
    const index_of_2026: Coord = get_coord(dist_a.get(2026).?, dist_b.get(2026).?, side_size);

    const desired_index_of_1: Coord = .init(47, 30);
    const desired_index_of_2: Coord = .init(29, 59);
    const desired_index_of_3: Coord = .init(56, 35);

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
fn get_coord(x: u32, y: u32, side_size: u32) Coord {
    return .init((x + side_size - y) / 2, (x + y - side_size) / 2);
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

fn parse(gpa: std.mem.Allocator, input: *std.Io.Reader) !std.AutoHashMap(u32, Links) {
    var map = std.AutoHashMap(u32, Links).init(gpa);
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
    return map;
}

fn bfs(
    gpa: std.mem.Allocator,
    map: *std.AutoHashMap(u32, Links),
    start: u32,
    capacity: usize,
) !std.AutoHashMap(u32, u32) {
    var dist = std.AutoHashMap(u32, u32).init(gpa);
    errdefer dist.deinit();

    var queue = try std.Deque(u32).initCapacity(gpa, capacity);
    defer queue.deinit(gpa);

    try dist.put(start, 0);
    try queue.pushBack(gpa, start);

    while (queue.popFront()) |node| {
        const d = dist.get(node).? + 1;
        const links = map.get(node).?;
        for (0..links.current) |i| {
            const nb = links.inner[i];
            if (dist.contains(nb)) continue;
            try dist.put(nb, d);
            try queue.pushBack(gpa, nb);
        }
    }
    return dist;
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
