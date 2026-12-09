test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 1853455);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 2663193);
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

const Direction = enum { above, below, left, right };

const WireState = enum {
    none,
    open, // for not determined
    vertical,
    horizontal,
    below_right,
    below_left,
    above_right,
    above_left,

    pub fn get_base_cost(self: @This()) u64 {
        return switch (self) {
            .vertical => 2,
            .horizontal => 3,
            .below_right => 5,
            .below_left => 7,
            .above_right => 11,
            .above_left => 13,
            else => 0,
        };
    }
    pub fn is_determined(self: @This()) bool {
        return self != .open;
    }
    pub fn is_linking_to(self: @This(), direction: Direction) bool {
        return switch (self) {
            .none, .open => false,
            .vertical => direction == .above or direction == .below,
            .horizontal => direction == .left or direction == .right,
            .below_left => direction == .below or direction == .left,
            .below_right => direction == .below or direction == .right,
            .above_left => direction == .above or direction == .left,
            .above_right => direction == .above or direction == .right,
        };
    }
    pub fn can_have_link_to(self: @This(), direction: Direction) bool {
        if (!self.is_determined()) {
            return true;
        } else {
            return self.is_linking_to(direction);
        }
    }
};

fn calculate_print_time(grid: []WireState) u64 {
    const side_size = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);

    var result: u64 = 0;
    for (grid, 0..) |value, i| {
        const top_mulplier = i / side_size;
        const left_mulplier = i % side_size;
        const mulplier = 1 + top_mulplier + left_mulplier * 1000;
        result += value.get_base_cost() * mulplier;
    }
    return result;
}

fn parse_grid(gpa: std.mem.Allocator, input: *std.Io.Reader) ![]WireState {
    var list = std.ArrayList(WireState).empty;
    defer list.deinit(gpa);
    while (try input.takeDelimiter('\n')) |line| {
        for (line) |char| {
            const node: WireState = switch (char) {
                '#' => .none,
                '|' => .vertical,
                '-' => .horizontal,
                'F' => .below_right,
                '7' => .below_left,
                'L' => .above_right,
                'J' => .above_left,
                '.' => .open,
                else => {
                    std.debug.print("{s}\n", .{line});
                    unreachable;
                },
            };
            try list.append(gpa, node);
        }
    }
    return try list.toOwnedSlice(gpa);
}

fn print_grid(gpa: std.mem.Allocator, grid: []WireState) !void {
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);

    var list_result = std.ArrayList(u8).empty;
    defer list_result.deinit(gpa);
    for (grid) |value| {
        const char: u8 = switch (value) {
            .above_left => 'J',
            .above_right => 'L',
            .open => '.',
            .none => '#',
            .below_left => '7',
            .below_right => 'F',
            .horizontal => '-',
            .vertical => '|',
        };
        try list_result.append(gpa, char);
    }
    const list_array = try list_result.toOwnedSlice(gpa);
    defer gpa.free(list_array);
    std.debug.print("Grid:\n", .{});
    for (0..side_size) |i| {
        std.debug.print("{s}\n", .{list_array[i * side_size .. (i + 1) * side_size]});
    }
}

fn try_solve_grid_most(grid: []WireState) void {
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);

    var determined_count: u64 = 0;
    while (true) {
        defer determined_count = 0;
        for (grid, 0..) |*node, i| {
            if (node.is_determined()) continue;
            const link_info = get_link_info(grid, i);
            if (link_info.get_single_case(true)) |state| {
                node.* = state;
                determined_count += 1;
            } else if (link_info.get_single_case(false)) |state| {
                node.* = state;
                determined_count += 1;
            }
        }
        if (determined_count == 0) break;
    }
}

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const grid = try parse_grid(gpa, input);
    defer gpa.free(grid);
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);
    try_solve_grid_most(grid);
    try print_grid(gpa, grid);
    return calculate_print_time(grid);
}

const Link = enum { none, linked, unsure };
const LinkInfo = struct {
    info: [4]Link,

    pub fn get_count(self: @This(), link_state: Link) u32 {
        var count: u32 = 0;
        for (self.info) |value| {
            if (value == link_state) {
                count += 1;
            }
        }
        return count;
    }

    pub fn get_single_case(self: @This(), strict: bool) ?WireState {
        var count: u32 = 0;
        var state: [4]bool = @splat(false);
        for (self.info, 0..) |value, i| {
            if (strict) {
                if (value == .linked) {
                    count += 1;
                    state[i] = true;
                }
            } else {
                if (value != .none) {
                    count += 1;
                    state[i] = true;
                }
            }
        }
        if (count == 2) {
            if (state[0]) {
                if (state[1]) {
                    return .vertical;
                } else if (state[2]) {
                    return .above_left;
                } else {
                    return .above_right;
                }
            } else if (state[1]) {
                if (state[2]) {
                    return .below_left;
                } else {
                    return .below_right;
                }
            } else {
                return .horizontal;
            }
        }
        return null;
    }
};

fn get_wire_state(d1: Direction, d2: Direction) WireState {
    if (d1 == d2) @panic("why");
    switch (d1) {
        .above => {
            if (d2 == .below) {
                return .vertical;
            } else if (d2 == .left) {
                return .above_left;
            } else if (d2 == .right) {
                return .above_right;
            }
        },
        .below => {
            if (d2 == .above) {
                return .vertical;
            } else if (d2 == .left) {
                return .below_left;
            } else if (d2 == .right) {
                return .below_right;
            }
        },
        .left => {
            if (d2 == .right) {
                return .horizontal;
            } else if (d2 == .above) {
                return .above_left;
            } else if (d2 == .below) {
                return .below_left;
            }
        },
        .right => {
            if (d2 == .left) {
                return .horizontal;
            } else if (d2 == .above) {
                return .above_right;
            } else if (d2 == .below) {
                return .below_right;
            }
        },
    }
    unreachable;
}

fn get_link_state(side_wire: WireState, side: Direction) Link {
    return switch (side_wire) {
        .none => .none,
        .open => .unsure,
        .above_left => if (side == .right or side == .below) .linked else .none,
        .above_right => if (side == .left or side == .below) .linked else .none,
        .below_left => if (side == .right or side == .above) .linked else .none,
        .below_right => if (side == .left or side == .above) .linked else .none,
        .horizontal => if (side == .left or side == .right) .linked else .none,
        .vertical => if (side == .below or side == .above) .linked else .none,
    };
}

fn get_link_info(grid: []WireState, i: usize) LinkInfo {
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);

    const x = i % side_size;
    const y = i / side_size;
    const above = if (y > 0) grid[i - side_size] else .none;
    const left = if (x > 0) grid[i - 1] else .none;
    const below = if (y < side_size - 1) grid[i + side_size] else .none;
    const right = if (x < side_size - 1) grid[i + 1] else .none;
    return .{
        .info = .{
            get_link_state(above, .above),
            get_link_state(below, .below),
            get_link_state(left, .left),
            get_link_state(right, .right),
        },
    };
}

fn direction_from_index(i: usize) Direction {
    return switch (i) {
        0 => .above,
        1 => .below,
        2 => .left,
        3 => .right,
        else => unreachable,
    };
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    const grid = try parse_grid(gpa, input);
    defer gpa.free(grid);
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);
    try_solve_grid_most(grid);
    //try print_grid(gpa, grid);
    // extra solve by assuming those with two cases
    var determined: usize = 1000;
    while (true) {
        //try print_grid(gpa, grid);
        for (grid, 0..) |node, i| {
            if (node.is_determined()) continue;
            const link_info = get_link_info(grid, i);
            if (link_info.get_count(.linked) == 1) {
                var direction: Direction = undefined;
                for (link_info.info, 0..) |value, j| {
                    if (value == .linked) {
                        direction = direction_from_index(j);
                        break;
                    }
                }
                var count: u32 = 0;
                var state: [4]bool = @splat(false);
                var guess_direction: [4]WireState = @splat(.none);
                for (link_info.info, 0..) |value, j| {
                    if (value == .unsure) {
                        count += 1;
                        state[j] = true;
                    }
                }
                for (state, 0..) |value, k| {
                    if (!value) continue;
                    const new_grid = try gpa.alloc(WireState, grid.len);
                    defer gpa.free(new_grid);
                    @memcpy(new_grid, grid);
                    const guess_state = get_wire_state(direction, direction_from_index(k));
                    new_grid[i] = guess_state;
                    guess_direction[k] = guess_state;
                    try_solve_grid_most(new_grid);
                    if (try found_small_round(gpa, new_grid)) {
                        state[k] = false;
                        count -= 1;
                    }
                }

                if (count == 1) {
                    for (state, 0..) |value, j| {
                        if (value) {
                            grid[i] = guess_direction[j];
                            try_solve_grid_most(grid);
                            //std.debug.print("resolved index {}\n", .{i});
                            determined += 1;
                            break;
                        }
                    }
                }
            }
        }
        if (determined == 0) {
            break;
        } else {
            determined -= 1;
        }
    }
    return calculate_print_time(grid);
}

fn found_small_round(gpa: std.mem.Allocator, grid: []WireState) !bool {
    const side_size: usize = std.math.sqrt(grid.len);
    std.debug.assert(side_size * side_size == grid.len);
    var pipe_count: usize = 0;
    for (grid) |cell| {
        if (cell != .none) pipe_count += 1;
    }

    // start for a index if we get back along possible road then return true
    var accessd = std.AutoHashMap(usize, void).init(gpa);
    defer accessd.deinit();
    for (0..grid.len) |i| {
        if (accessd.contains(i) or grid[i] == .none or grid[i] == .open) continue;
        var index: usize = i;
        var last_index: usize = 11111111;
        var current_step: usize = 0;
        while (true) {
            try accessd.put(index, {});
            const link_info = get_link_info(grid, index);
            var found_next = false;
            var found_valid = false;
            for (link_info.info, 0..) |value, j| {
                if (value == .linked) {
                    found_next = true;
                    const next = switch (j) {
                        0 => index - side_size,
                        1 => index + side_size,
                        2 => index - 1,
                        3 => index + 1,
                        else => unreachable,
                    };
                    if (next == last_index) {
                        continue;
                    }
                    found_valid = true;
                    last_index = index;
                    index = next;
                    current_step += 1;
                    break;
                }
            }
            if (!found_next or !found_valid) {
                break;
            }
            if (index == i) {
                if (current_step < pipe_count) {
                    std.debug.print("found small round with {} items\n", .{current_step});
                    return true;
                } else {
                    break;
                }
            }
        }
    }
    return false;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\..........
    \\.|.F..|...
    \\..|....-..
    \\...L.F-..J
    \\L...#...-.
    \\.....-...|
    \\..7#L..|..
    \\|.........
    \\..||..-.-.
    \\..........
;

const resource = "resource/2026/day9.txt";
const builtin = @import("builtin");
const std = @import("std");
