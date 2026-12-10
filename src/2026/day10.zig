test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 48384);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 11424);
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
const Tile = enum { wall, shelter, path };
const Robot = struct {
    index: usize,
    avaliable_move: [4]bool = @splat(false),
};

const Id = struct {
    state: []usize,
    cost: usize,
};

const Region = struct {
    grid: []Tile,
    robots: []usize,
    shelters: []usize,
    row: usize,
    col: usize,

    pub fn slove_region(self: *Self, gpa: std.mem.Allocator) !u64 {
        var result: u64 = 0;
        for (self.robots) |robot| {
            const cost = try solve_single_robot(self, robot, gpa);
            //std.debug.print("cost for {} is {}\n", .{ robot, cost });
            result += cost;
        }
        return result;
    }
    fn calculate_hash(state: []usize, size: usize) u256 {
        var result: u256 = 1;
        const size_256: u256 = @intCast(size);
        for (state) |value| {
            result = result * size_256 + @as(u256, @intCast(value));
        }
        return result;
    }
    fn compare(self: *Self, a: Id, b: Id) std.math.Order {
        const a_cost = calculate_cost(self, a);
        const b_cost = calculate_cost(self, b);
        if (a_cost > b_cost) return .gt;
        if (a_cost < b_cost) return .lt;
        return .eq;
    }
    fn calculate_cost(self: *Self, a: Id) u64 {
        var cost_total: u64 = 0;
        for (a.state, 0..) |state, i| {
            const row = state / self.col;
            const col = state % self.col;
            const target = self.shelters[i];
            const target_row = target / self.col;
            const target_col = target % self.col;
            cost_total += @abs(target_row - row) + @abs(target_col - col) + a.cost;
        }
        return cost_total;
    }
    // A star works, but still minutes to finish running
    pub fn solve_all_robot(self: *Self, gpa: std.mem.Allocator) !u64 {
        var queue = std.PriorityDequeue(Id, *Self, compare).initContext(self);
        defer {
            for (queue.items) |value| {
                gpa.free(value.state);
            }
            queue.deinit(gpa);
        }
        var visited = std.AutoHashMap(u256, void).init(gpa);
        defer visited.deinit();
        const robot_num = self.robots.len;
        const first = try gpa.alloc(usize, robot_num);
        std.debug.print("first: {any}\n", .{self.robots});
        @memcpy(first, self.robots);
        try queue.push(gpa, .{ .state = first, .cost = 0 });
        var total: usize = 0;
        while (queue.popMin()) |next_state| {
            defer gpa.free(next_state.state);
            //std.debug.print("{any}\n", .{next_state});
            total += 1;
            const state_num = calculate_hash(next_state.state, self.grid.len);
            if (total % 10000000 == 0) {
                std.debug.print("reached {} {any}\n", .{ total, next_state });
                visited.clearAndFree();
            }
            if (visited.contains(state_num)) {
                continue;
            } else {
                try visited.put(state_num, {});
            }
            //std.debug.print("checking: {any}\n", .{next_state.state});
            var all_ok = true;
            for (next_state.state) |value| {
                if (self.grid[value] != .shelter) {
                    all_ok = false;
                    break;
                }
            }
            if (all_ok) {
                std.debug.print("cost is {} after {} checks\n", .{ next_state.cost, total });
                return next_state.cost;
            }
            const actions = self.find_avaliable_direction(next_state.state);
            //std.debug.print("{any}\n", .{actions});
            if (actions[0]) {
                const next = try gpa.alloc(usize, robot_num);
                for (next_state.state, 0..) |value, i| {
                    if (value % self.col > 0 and self.grid[value - 1] != .wall) {
                        next[i] = value - 1;
                    } else {
                        next[i] = value;
                    }
                }
                try queue.push(gpa, .{ .state = next, .cost = next_state.cost + 1 });
            }
            if (actions[1]) {
                const next = try gpa.alloc(usize, robot_num);
                for (next_state.state, 0..) |value, i| {
                    if (value % self.col < self.col - 1 and self.grid[value + 1] != .wall) {
                        next[i] = value + 1;
                    } else {
                        next[i] = value;
                    }
                }
                try queue.push(gpa, .{ .state = next, .cost = next_state.cost + 1 });
            }
            if (actions[2]) {
                const next = try gpa.alloc(usize, robot_num);
                for (next_state.state, 0..) |value, i| {
                    if (value / self.col > 0 and self.grid[value - self.col] != .wall) {
                        next[i] = value - self.col;
                    } else {
                        next[i] = value;
                    }
                }
                try queue.push(gpa, .{ .state = next, .cost = next_state.cost + 1 });
            }
            if (actions[3]) {
                const next = try gpa.alloc(usize, robot_num);
                for (next_state.state, 0..) |value, i| {
                    if (value / self.col < self.row - 1 and self.grid[value + self.col] != .wall) {
                        next[i] = value + self.col;
                    } else {
                        next[i] = value;
                    }
                }
                //std.debug.print("append: {any}\n", .{next});
                try queue.push(gpa, .{ .state = next, .cost = next_state.cost + 1 });
            }
        }
        @panic("not found avaliable shelter");
    }
    fn find_avaliable_direction(self: *Self, robots: []usize) [4]bool {
        var bits: [4]bool = @splat(false);
        for (robots) |index| {
            const row_index = index / self.col;
            const col_index = index % self.col;
            if (col_index > 0) {
                const target = index - 1;
                if (self.grid[target] != .wall) {
                    bits[0] = true;
                }
            }
            if (col_index < self.col - 1) {
                const target = index + 1;
                if (self.grid[target] != .wall) {
                    bits[1] = true;
                }
            }
            if (row_index > 0) {
                const target = index - self.col;
                if (self.grid[target] != .wall) {
                    bits[2] = true;
                }
            }
            if (row_index < self.row - 1) {
                const target = index + self.col;
                if (self.grid[target] != .wall) {
                    bits[3] = true;
                }
            }
            if (std.mem.allEqual(bool, &bits, true)) return bits;
        }
        return bits;
    }

    fn solve_single_robot(self: *Self, robot: usize, gpa: std.mem.Allocator) !u64 {
        var queue = std.Deque(@Vector(2, usize)).empty;
        defer queue.deinit(gpa);
        var visited = std.AutoHashMap(usize, void).init(gpa);
        defer visited.deinit();
        try queue.pushBack(gpa, .{ robot, 0 });
        while (queue.popFront()) |next_index| {
            //std.debug.print("Checing index {},{}\n", .{ next_index[0] / self.col, next_index[0] % self.col });
            try visited.put(next_index[0], {});
            if (self.grid[next_index[0]] == .shelter) {
                //std.debug.print("found!\n", .{});
                return next_index[1];
            } else {
                //std.debug.print("{any}\n", .{self.grid[next_index[0]]});
            }
            const row_index = next_index[0] / self.col;
            const col_index = next_index[0] % self.col;
            if (col_index > 0) {
                const target = next_index[0] - 1;
                if (self.grid[target] != .wall and !visited.contains(target)) {
                    try queue.pushBack(gpa, .{ target, next_index[1] + 1 });
                }
            }
            if (col_index < self.col - 1) {
                const target = next_index[0] + 1;
                if (self.grid[target] != .wall and !visited.contains(target)) {
                    try queue.pushBack(gpa, .{ target, next_index[1] + 1 });
                }
            }
            if (row_index > 0) {
                const target = next_index[0] - self.col;
                if (self.grid[target] != .wall and !visited.contains(target)) {
                    try queue.pushBack(gpa, .{ target, next_index[1] + 1 });
                }
            }
            if (row_index < self.row - 1) {
                const target = next_index[0] + self.col;
                if (self.grid[target] != .wall and !visited.contains(target)) {
                    try queue.pushBack(gpa, .{ target, next_index[1] + 1 });
                }
            }
        }
        @panic("not found avaliable shelter");
    }
    pub fn print_region(self: *Self) void {
        std.debug.print("Region: col: {}, row: {}, robots: {any}\n", .{ self.col, self.row, self.robots });
        for (self.grid, 0..) |value, i| {
            switch (value) {
                .wall => std.debug.print("#", .{}),
                .path => std.debug.print(".", .{}),
                .shelter => std.debug.print("S", .{}),
            }
            if ((i + 1) % self.col == 0) {
                std.debug.print("\n", .{});
            }
        }
        std.debug.print("\n", .{});
    }
    const Self = @This();
};

const State = enum { waiting, parsing };

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var regions = try std.ArrayList(Region).initCapacity(gpa, 3);
    defer {
        for (regions.items) |region| {
            gpa.free(region.grid);
            gpa.free(region.robots);
            gpa.free(region.shelters);
        }
        regions.deinit(gpa);
    }
    var grid = std.ArrayList(Tile).empty;
    var robots = std.ArrayList(usize).empty;
    var shelters = std.ArrayList(usize).empty;
    var col: usize = undefined;
    var row: usize = 0;
    var state = State.waiting;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) {
            state = State.waiting;
            try regions.append(gpa, .{
                .row = row,
                .col = col,
                .grid = try grid.toOwnedSlice(gpa),
                .robots = try robots.toOwnedSlice(gpa),
                .shelters = try shelters.toOwnedSlice(gpa),
            });
            row = 0;
            continue;
        }
        state = State.parsing;
        col = line.len;

        for (line, 0..) |char, i| {
            if (char == '@') {
                //std.debug.print("col {}, rol :{}\n", .{ col, row });
                try robots.append(gpa, i + col * row);
            } else if (char == 'S') {
                try shelters.append(gpa, i + col * row);
            }
            const tile: Tile = switch (char) {
                '#' => .wall,
                '.' => .path,
                '@' => .path,
                'S' => .shelter,
                else => unreachable,
            };
            try grid.append(gpa, tile);
        }
        row += 1;
    }
    if (state == .parsing) {
        try regions.append(gpa, .{
            .row = row,
            .col = col,
            .grid = try grid.toOwnedSlice(gpa),
            .robots = try robots.toOwnedSlice(gpa),
            .shelters = try shelters.toOwnedSlice(gpa),
        });
    }
    for (regions.items) |*region| {
        region.print_region();
    }
    var result: u64 = 1;
    for (regions.items) |*region| {
        result *= try region.slove_region(gpa);
    }
    return result;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var regions = try std.ArrayList(Region).initCapacity(gpa, 3);
    defer {
        for (regions.items) |region| {
            gpa.free(region.grid);
            gpa.free(region.robots);
            gpa.free(region.shelters);
        }
        regions.deinit(gpa);
    }
    var grid = std.ArrayList(Tile).empty;
    var robots = std.ArrayList(usize).empty;
    var shelters = std.ArrayList(usize).empty;
    var col: usize = undefined;
    var row: usize = 0;
    var state = State.waiting;
    while (try input.takeDelimiter('\n')) |line| {
        if (line.len == 0) {
            state = State.waiting;
            try regions.append(gpa, .{
                .row = row,
                .col = col,
                .grid = try grid.toOwnedSlice(gpa),
                .robots = try robots.toOwnedSlice(gpa),
                .shelters = try shelters.toOwnedSlice(gpa),
            });
            row = 0;
            continue;
        }
        state = State.parsing;
        col = line.len;

        for (line, 0..) |char, i| {
            if (char == '@') {
                //std.debug.print("col {}, rol :{}\n", .{ col, row });
                try robots.append(gpa, i + col * row);
            } else if (char == 'S') {
                try shelters.append(gpa, i + col * row);
            }
            const tile: Tile = switch (char) {
                '#' => .wall,
                '.' => .path,
                '@' => .path,
                'S' => .shelter,
                else => unreachable,
            };
            try grid.append(gpa, tile);
        }
        row += 1;
    }
    if (state == .parsing) {
        try regions.append(gpa, .{
            .row = row,
            .col = col,
            .grid = try grid.toOwnedSlice(gpa),
            .robots = try robots.toOwnedSlice(gpa),
            .shelters = try shelters.toOwnedSlice(gpa),
        });
    }
    for (regions.items) |*region| {
        region.print_region();
    }
    var result: u64 = 1;
    for (regions.items) |*region| {
        result *= try region.solve_all_robot(gpa);
    }
    return result;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\###################
    \\#@#...#@....#@....#
    \\#.#.#.#.###.#.#####
    \\#...#.#.#.#.#.#...#
    \\#.#####.#.#.#.#.#.#
    \\#....S#...#S#...#S#
    \\###################
    \\
    \\#########################
    \\#@..#.#@....#@..#.#@....#
    \\#.###.#.#####.#.#.#####.#
    \\#.....#.#...#.#.#.#.#...#
    \\#####.#.#.###.###.#.#.###
    \\#....S#....S#....S#....S#
    \\#########################
    \\
    \\#########################
    \\#@..#...#@....#.#@......#
    \\#.#.#.#.#.#####.#.#.#####
    \\#.#...#.#.#.....#.#.....#
    \\#.#######.#.###.#.#####.#
    \\#...#...#.#...#.#.#...#.#
    \\#.#.#.###.###.#.#.###.#.#
    \\#.#....S#.....#S#...#..S#
    \\#########################
;

const resource = "resource/2026/day10.txt";
const builtin = @import("builtin");
const std = @import("std");
