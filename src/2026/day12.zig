test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 19472200);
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

const Cost = enum(i64) {
    nil = -1,
    _,
};

const Room = struct {
    id: u8,
    template: []const u8,
    costs: [6]Cost, // order l-> u,r,d u-> r,d d->r

    pub fn print_room(self: @This()) void {
        std.debug.print("Room: \"{c}\"\n", .{self.id});
        const size = std.math.sqrt(self.template.len);
        std.debug.print("Pattern:\n", .{});
        for (0..size) |i| {
            std.debug.print("{s}\n", .{self.template[size * i .. size * (i + 1)]});
        }
        std.debug.print("Costs:\n", .{});
        for (self.costs) |cost| {
            std.debug.print("{any}", .{cost});
        }
    }
};

const WorkSpace = struct {
    room_map: std.AutoHashMap(u8, Room),

    pub fn deinit(self: *@This()) void {
        const gpa = self.room_map.allocator;
        var deinit_iter = self.room_map.valueIterator();
        while (deinit_iter.next()) |next| {
            gpa.free(next.template);
        }
        self.room_map.deinit();
    }

    pub fn print_work_space(self: @This()) void {
        std.debug.print("Total: {} rooms\n", .{self.room_map.count()});
        var print_iter = self.room_map.valueIterator();
        while (print_iter.next()) |next| {
            next.print_room();
        }
    }
};

const State = enum { waiting, id, template, costs };

pub fn parse_work_space(gpa: std.mem.Allocator, lines: []const u8) !WorkSpace {
    var map = std.AutoHashMap(u8, Room).init(gpa);
    var line_spliter = std.mem.splitAny(u8, lines, "\n");
    var state = State.id;
    var temp_id: u8 = undefined;
    var temp_template: []const u8 = undefined;
    var temp_template_list: std.ArrayList(u8) = .empty;
    defer temp_template_list.deinit(gpa);
    var temp_map: []const u8 = undefined;
    var temp_map_list: std.ArrayList(u8) = .empty;
    defer temp_map_list.deinit(gpa);

    var temp_cost: [6]Cost = undefined;
    while (line_spliter.next()) |line| {
        //std.debug.print("state: {any} {s}\n", .{ state, line });
        if (line.len == 0) {
            state = blk: switch (state) {
                .waiting => {
                    std.debug.print("here\n", .{});
                    try map.put(temp_id, .{ .costs = temp_cost, .id = temp_id, .template = temp_template });
                    break :blk .id;
                },
                .id => .template,
                .template => {
                    temp_template = try temp_template_list.toOwnedSlice(gpa);
                    break :blk .costs;
                },
                .costs => {
                    temp_map = try temp_map_list.toOwnedSlice(gpa);
                    defer gpa.free(temp_map);
                    temp_cost = try resolve_costs_from_maps(gpa, temp_map);
                    break :blk .waiting;
                },
            };
            std.debug.print("jump {any}\n", .{state});
            continue;
        }
        switch (state) {
            .id => temp_id = line[6],
            .template => try temp_template_list.appendSlice(gpa, line),
            .costs => try temp_map_list.appendSlice(gpa, line),
            else => {},
        }
    }
    // extra process for last room
    if (state == .costs) {
        temp_map = try temp_map_list.toOwnedSlice(gpa);
        temp_map_list = .empty;
        defer gpa.free(temp_map);
        temp_cost = try resolve_costs_from_maps(gpa, temp_map);
        try map.put(temp_id, .{ .costs = temp_cost, .id = temp_id, .template = temp_template });
    }
    return .{
        .room_map = map,
    };
}

// map :
fn resolve_costs_from_maps(gpa: std.mem.Allocator, temp_map: []const u8) ![6]Cost {
    const side_size = std.math.sqrt(temp_map.len);
    std.debug.assert(side_size * side_size == temp_map.len);
    std.debug.assert(side_size % 2 == 1);
    const half = (side_size + 1) / 2;
    const left = (half - 1) * side_size;
    const up = half - 1;
    const right = half * side_size - 1;
    const down = side_size * side_size - half;
    return .{
        try bfs_path_finding(gpa, temp_map, left, up),
        try bfs_path_finding(gpa, temp_map, left, right),
        try bfs_path_finding(gpa, temp_map, left, down),
        try bfs_path_finding(gpa, temp_map, up, right),
        try bfs_path_finding(gpa, temp_map, up, down),
        try bfs_path_finding(gpa, temp_map, right, down),
    };
}

fn bfs_path_finding(gpa: std.mem.Allocator, temp_map: []const u8, pos_a: usize, pos_b: usize) !Cost {
    const size = std.math.sqrt(temp_map.len);
    std.debug.assert(size * size == temp_map.len);
    std.debug.assert(size % 2 == 1);

    var queue: std.Deque(struct { coord: usize, cost: i32 }) = .empty;
    defer queue.deinit(gpa);
    var visited: std.AutoHashMap(usize, void) = .init(gpa);
    defer visited.deinit();
    try queue.pushBack(gpa, .{ .coord = pos_a, .cost = 0 });
    while (queue.popFront()) |next| {
        //std.debug.print("next\n", .{});
        if (visited.contains(next.coord)) {
            continue;
        } else {
            try visited.put(next.coord, {});
        }
        if (pos_b == next.coord) {
            return @fromBackingInt(@intCast(next.cost + 1));
        }
        const x = next.coord % size;
        const y = next.coord / size;
        if (y > 0 and temp_map[next.coord - size] == '.') {
            try queue.pushBack(gpa, .{ .coord = next.coord - size, .cost = next.cost + 1 });
        }
        if (y < size - 1 and temp_map[next.coord + size] == '.') {
            try queue.pushBack(gpa, .{ .coord = next.coord + size, .cost = next.cost + 1 });
        }
        if (x > 0 and temp_map[next.coord - 1] == '.') {
            try queue.pushBack(gpa, .{ .coord = next.coord - 1, .cost = next.cost + 1 });
        }
        if (x < size - 1 and temp_map[next.coord + 1] == '.') {
            try queue.pushBack(gpa, .{ .coord = next.coord + 1, .cost = next.cost + 1 });
        }
    }
    return .nil;
}

const Side = enum(u2) { left = 0, up = 1, right = 2, down = 3 };

fn opposite(s: Side) Side {
    return switch (s) {
        .left => .right,
        .up => .down,
        .right => .left,
        .down => .up,
    };
}

const IndexWithSide = struct {
    index: usize,
    side: Side,
};

fn resolve_costs_from_template(gpa: std.mem.Allocator, prev: *const WorkSpace, template: []const u8) ![6]Cost {
    const side_size = std.math.sqrt(template.len);
    std.debug.assert(side_size * side_size == template.len);
    std.debug.assert(side_size % 2 == 1);
    const half = (side_size + 1) / 2;
    const left = (half - 1) * side_size;
    const up = half - 1;
    const right = half * side_size - 1;
    const down = side_size * side_size - half;
    return .{
        try dijkstra_path_finding(gpa, prev, template, .{ .index = left, .side = .left }, .{ .index = up, .side = .up }),
        try dijkstra_path_finding(gpa, prev, template, .{ .index = left, .side = .left }, .{ .index = right, .side = .right }),
        try dijkstra_path_finding(gpa, prev, template, .{ .index = left, .side = .left }, .{ .index = down, .side = .down }),
        try dijkstra_path_finding(gpa, prev, template, .{ .index = up, .side = .up }, .{ .index = right, .side = .right }),
        try dijkstra_path_finding(gpa, prev, template, .{ .index = up, .side = .up }, .{ .index = down, .side = .down }),
        try dijkstra_path_finding(gpa, prev, template, .{ .index = right, .side = .right }, .{ .index = down, .side = .down }),
    };
}

fn dijkstra_path_finding(gpa: std.mem.Allocator, prev: *const WorkSpace, template: []const u8, pos_a: IndexWithSide, pos_b: IndexWithSide) !Cost {
    const size = std.math.sqrt(template.len);
    const len = template.len;

    // pick up passable room
    const start_id = template[pos_a.index];
    _ = prev.room_map.get(start_id) orelse return .nil;
    const end_id = template[pos_b.index];
    const end_room = prev.room_map.get(end_id) orelse return .nil;

    const state_count = len * 4;
    const dist = try gpa.alloc(i64, state_count);
    defer gpa.free(dist);
    @memset(dist, -1);

    var queue = std.PriorityQueue(IndexWithState, void, compare).initContext({});
    defer queue.deinit(gpa);

    const start_from = pos_a.side;
    const start_state = pos_a.index * 4 + @backingInt(start_from);
    dist[start_state] = 0;
    try queue.push(gpa, .{ .dist = 0, .state = start_state });

    const DirInfo = struct { dir: Side, dy: i32, dx: i32 };
    const dirs = [4]DirInfo{
        .{ .dir = .up, .dy = -1, .dx = 0 },
        .{ .dir = .down, .dy = 1, .dx = 0 },
        .{ .dir = .left, .dy = 0, .dx = -1 },
        .{ .dir = .right, .dy = 0, .dx = 1 },
    };

    while (queue.pop()) |cur| {
        if (cur.dist > dist[cur.state]) continue;

        const i = cur.state / 4;
        const from: Side = @fromBackingInt(@intCast(@as(u2, @intCast(cur.state % 4))));

        const id = template[i];
        const room = prev.room_map.get(id).?;
        const room_costs = room.costs;

        const x = i % size;
        const y = i / size;

        for (dirs) |dir| {
            // going back will cause a bigger cost
            if (dir.dir == from) continue;

            const next_x_i = @as(i32, @intCast(x)) + dir.dx;
            const next_y_i = @as(i32, @intCast(y)) + dir.dy;
            if (next_x_i < 0 or next_y_i < 0) continue;
            const next_x: usize = @intCast(next_x_i);
            const next_y: usize = @intCast(next_y_i);
            if (next_x >= size or next_y >= size) continue;

            const cost = get_cost_this_way(room_costs, from, dir.dir) orelse continue;

            const next_i = next_y * size + next_x;
            const next_from = opposite(dir.dir);
            const next_state = next_i * 4 + @backingInt(next_from);
            const next_dist = cur.dist + cost;
            if (dist[next_state] == -1 or next_dist < dist[next_state]) {
                dist[next_state] = next_dist;
                try queue.push(gpa, .{ .dist = next_dist, .state = next_state });
            }
        }
    }

    // pass through dest
    const end_to = pos_b.side;
    var best: i64 = -1;
    var from_dir: usize = 0;
    while (from_dir < 4) : (from_dir += 1) {
        const state = pos_b.index * 4 + from_dir;
        if (dist[state] == -1) continue;
        const from: Side = @fromBackingInt(@intCast(@as(u2, @intCast(from_dir))));
        const cost = get_cost_this_way(end_room.costs, from, end_to) orelse continue;
        const total = dist[state] + cost;
        if (best == -1 or total < best) best = total;
    }

    if (best < 0) return .nil;
    return @fromBackingInt(@intCast(best));
}

const IndexWithState = struct { dist: i64, state: usize };

fn compare(_: void, a: IndexWithState, b: IndexWithState) std.math.Order {
    return std.math.order(a.dist, b.dist);
}

fn get_cost_this_way(costs: [6]Cost, index_from: Side, index_to: Side) ?i64 {
    // this should be impossible
    if (index_from == index_to) return null;
    const index = get_size_index(index_from, index_to) orelse return null;
    const cost = costs[index];
    if (cost == .nil) return null;
    return @backingInt(cost);
}

fn get_size_index(index_from_side: Side, index_to_side: Side) ?usize {
    return switch (index_from_side) {
        .left => switch (index_to_side) {
            .left => null,
            .up => 0,
            .right => 1,
            .down => 2,
        },
        .up => switch (index_to_side) {
            .left => 0,
            .up => null,
            .right => 3,
            .down => 4,
        },
        .right => switch (index_to_side) {
            .left => 1,
            .up => 3,
            .right => null,
            .down => 5,
        },
        .down => switch (index_to_side) {
            .left => 2,
            .up => 4,
            .right => 5,
            .down => null,
        },
    };
}

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const lines = try input.allocRemaining(gpa, .unlimited);
    defer gpa.free(lines);

    const initial = try parse_work_space(gpa, lines);
    var current = initial;
    defer current.deinit();

    var i: usize = 0;
    while (i < 9) : (i += 1) {
        var next_map = std.AutoHashMap(u8, Room).init(gpa);

        var it = current.room_map.valueIterator();
        while (it.next()) |prev_room| {
            const new_template = try gpa.dupe(u8, prev_room.template);
            const new_costs = try resolve_costs_from_template(gpa, &current, new_template);
            try next_map.put(prev_room.id, .{ .id = prev_room.id, .template = new_template, .costs = new_costs });
        }
        current.deinit();
        current = .{ .room_map = next_map };
    }
    // cost is from a then pass b
    return @as(u64, @intCast(@backingInt(current.room_map.get('T').?.costs[1]))) - 1;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    _ = gpa;
    _ = input;
    // @todo: implement here
    return 0;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\Room "T":
    \\
    \\92tt9
    \\2929t
    \\TTt2T
    \\ttt29
    \\99t9t
    \\
    \\##.##
    \\##..#
    \\..#..
    \\#...#
    \\##.##
    \\
    \\
    \\Room "t":
    \\
    \\t9tt9
    \\9t2tt
    \\t9t9t
    \\tt22t
    \\9tt29
    \\
    \\##.##
    \\##..#
    \\..#..
    \\#..##
    \\##.##
    \\
    \\
    \\Room "9":
    \\
    \\92229
    \\ttt9t
    \\t2ttt
    \\t9t29
    \\9tt9t
    \\
    \\##.##
    \\###.#
    \\..#..
    \\#.###
    \\##.##
    \\
    \\
    \\Room "2":
    \\
    \\92299
    \\222t2
    \\222t2
    \\9t222
    \\29229
    \\
    \\##.##
    \\#..##
    \\..#..
    \\##..#
    \\##.##
;

const resource = "resource/2026/day12.txt";
const builtin = @import("builtin");
const std = @import("std");
