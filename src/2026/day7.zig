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
    _ = gpa;
    _ = input;
    return 0;
}
// for matrix
var global_index: usize = 0;

const VariableTable = struct {
    inner: std.StringHashMap(usize),

    pub fn put(self: *@This(), name: []const u8) !void {
        if (!self.inner.contains(name)) {
            try self.inner.put(name, global_index);
            global_index += 1;
        }
    }
    pub fn get_index(self: *@This(), name: []const u8) usize {
        if (self.inner.get(name)) |index| {
            return index;
        }
        // unreachable
        return 114514;
    }
};
// aviod tricky problem,
const Matrix = []f64;

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    // ok, see this puzzel as a linear algebra problem then, try learn about guass elimination to resolve it
    const alloced_input = try input.allocRemaining(gpa, .unlimited);
    defer gpa.free(alloced_input);
    var variables = VariableTable{ .inner = .init(gpa) };
    defer {
        variables.inner.deinit();
    }
    var exprs: usize = 0;
    // first determine matrix row and col num
    {
        var line_spliter = std.mem.splitAny(u8, alloced_input, "\n");
        while (line_spliter.next()) |line| {
            exprs += 1;
            var token_iter = std.mem.splitAny(u8, line, " ");
            const identifier = token_iter.next().?;
            try variables.put(identifier);
            // is
            _ = token_iter.next();
            const third_token = token_iter.next().?;
            if (std.mem.eql(u8, third_token, "at")) {} else if (std.mem.eql(u8, third_token, "between")) {
                const identifier_1 = token_iter.next().?;
                // and
                _ = token_iter.next().?;
                const identifier_2 = token_iter.next().?;
                try variables.put(identifier_1);
                try variables.put(identifier_2);
            } else {
                const relative_loc_token = third_token;
                var relative_loc_iter = std.mem.splitAny(u8, relative_loc_token, ",");
                _ = relative_loc_iter.next();
                _ = relative_loc_iter.next();
                // from
                _ = token_iter.next().?;
                const identifier_base = token_iter.next().?;
                try variables.put(identifier_base);
            }
        }
    }
    // fill matrix
    const matrix: Matrix = try gpa.alloc(f64, exprs * global_index);
    defer gpa.free(matrix);
    for (matrix) |*value| {
        value.* = 0;
    }
    const rhs_x: []f64 = try gpa.alloc(f64, exprs);
    defer gpa.free(rhs_x);
    const rhs_y: []f64 = try gpa.alloc(f64, exprs);
    defer gpa.free(rhs_y);

    var line_spliter = std.mem.splitAny(u8, alloced_input, "\n");
    var current: usize = 0;
    while (line_spliter.next()) |line| {
        defer current += 1;
        var token_iter = std.mem.splitAny(u8, line, " ");
        const identifier = token_iter.next().?;
        const id_index = variables.get_index(identifier);
        // is
        _ = token_iter.next();
        const third_token = token_iter.next().?;
        if (std.mem.eql(u8, third_token, "at")) {
            const direct_loc_token = token_iter.next().?;
            var direct_loc_iter = std.mem.splitAny(u8, direct_loc_token, ",");
            const x_coord = try std.fmt.parseInt(i32, direct_loc_iter.next().?, 10);
            const y_coord = try std.fmt.parseInt(i32, direct_loc_iter.next().?, 10);
            rhs_x[current] = @floatFromInt(x_coord);
            rhs_y[current] = @floatFromInt(y_coord);
            matrix[current * global_index + id_index] = 1;
        } else if (std.mem.eql(u8, third_token, "between")) {
            const identifier_1 = token_iter.next().?;
            // and
            _ = token_iter.next().?;
            const identifier_2 = token_iter.next().?;
            const id_index_1 = variables.get_index(identifier_1);
            const id_index_2 = variables.get_index(identifier_2);
            matrix[current * global_index + id_index] = -2;
            matrix[current * global_index + id_index_1] = 1;
            matrix[current * global_index + id_index_2] = 1;
            rhs_x[current] = 0;
            rhs_y[current] = 0;
        } else {
            const relative_loc_token = third_token;
            var relative_loc_iter = std.mem.splitAny(u8, relative_loc_token, ",");
            const x_offset = try std.fmt.parseInt(i32, relative_loc_iter.next().?, 10);
            const y_offset = try std.fmt.parseInt(i32, relative_loc_iter.next().?, 10);
            // from
            _ = token_iter.next().?;
            const identifier_base = token_iter.next().?;
            const id_index_base = variables.get_index(identifier_base);
            matrix[current * global_index + id_index] = 1;
            matrix[current * global_index + id_index_base] = -1;
            rhs_x[current] = @floatFromInt(x_offset);
            rhs_y[current] = @floatFromInt(y_offset);
        }
    }
    // resolve
    var result = try matrix_utils.gaussianEliminate(gpa, matrix, rhs_x, rhs_y, exprs, global_index);
    defer result.deinit(gpa);
    const identifier_SHOVEL: []const u8 = &.{ 'S', 'H', 'O', 'V', 'E', 'L' };
    const identifier_X: []const u8 = &.{'X'};

    const shovel_idx = variables.get_index(identifier_SHOVEL);
    const x_idx = variables.get_index(identifier_X);
    const sol_x: []?f64 = try gpa.alloc(?f64, global_index);
    defer gpa.free(sol_x);
    const sol_y: []?f64 = try gpa.alloc(?f64, global_index);
    defer gpa.free(sol_y);
    try matrix_utils.backSubstitute(matrix, rhs_x, rhs_y, result.pivot_cols, result.rank, exprs, global_index, sol_x, sol_y);

    if (sol_x[shovel_idx]) |vx| {
        if (sol_y[shovel_idx]) |vy| {
            std.debug.print("SHOVEL = ({d},{d})\n", .{ @round(vx), @round(vy) });
        }
    }
    if (sol_x[x_idx]) |vx| {
        if (sol_y[x_idx]) |vy| {
            std.debug.print("X = ({d},{d})\n", .{ @round(vx), @round(vy) });
        }
    }
    return 0;
}

pub fn main(init: std.process.Init) !void {
    try solve_1(init.gpa, init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\A is at 10606,13707
    \\B is +17,-161 from A
    \\C is -91,+60 from D
    \\RR is -91,+60 from D
    \\E is at 10379,13888
    \\G is +0,-0 from H
    \\SHOVEL is between F and C
    \\F is at 9960,13817
    \\D is between E and B
;

const resource = "resource/2026/day7.txt";
const builtin = @import("builtin");
const std = @import("std");

const matrix_utils = struct {
    pub const ElimResult = struct {
        rank: usize,
        pivot_cols: []usize,

        pub fn deinit(self: *@This(), gpa: std.mem.Allocator) void {
            gpa.free(self.pivot_cols);
        }
    };

    pub fn gaussianEliminate(
        gpa: std.mem.Allocator,
        mat: []f64,
        rhs_x: []f64,
        rhs_y: []f64,
        nrows: usize,
        nvars: usize,
    ) !ElimResult {
        const max_rank = @min(nrows, nvars);
        var pivot_cols = try gpa.alloc(usize, max_rank);
        errdefer gpa.free(pivot_cols);

        var rank: usize = 0;
        var row: usize = 0;
        var col: usize = 0;

        while (row < nrows and col < nvars) : (col += 1) {
            var pivot_row: ?usize = null;
            var max_abs: f64 = 0;
            for (row..nrows) |r| {
                const v = @abs(mat[r * nvars + col]);
                if (v > max_abs) {
                    max_abs = v;
                    pivot_row = r;
                }
            }
            if (max_abs < 1e-9) continue;

            const pr = pivot_row.?;
            if (pr != row) {
                for (0..nvars) |c| {
                    const tmp = mat[row * nvars + c];
                    mat[row * nvars + c] = mat[pr * nvars + c];
                    mat[pr * nvars + c] = tmp;
                }
                std.mem.swap(f64, &rhs_x[row], &rhs_x[pr]);
                std.mem.swap(f64, &rhs_y[row], &rhs_y[pr]);
            }

            // 向下消元
            const pv = mat[row * nvars + col];
            for (row + 1..nrows) |r| {
                const factor = mat[r * nvars + col] / pv;
                if (factor == 0) continue;
                for (col..nvars) |c| {
                    mat[r * nvars + c] -= factor * mat[row * nvars + c];
                }
                rhs_x[r] -= factor * rhs_x[row];
                rhs_y[r] -= factor * rhs_y[row];
            }

            pivot_cols[rank] = col;
            rank += 1;
            row += 1;
        }

        return .{ .rank = rank, .pivot_cols = pivot_cols };
    }

    pub fn backSubstitute(
        mat: []const f64,
        rhs_x: []const f64,
        rhs_y: []const f64,
        pivot_cols: []const usize,
        rank: usize,
        nrows: usize,
        nvars: usize,
        sol_x: []?f64,
        sol_y: []?f64,
    ) !void {
        for (rank..nrows) |r| {
            var all_zero = true;
            for (0..nvars) |c| {
                if (@abs(mat[r * nvars + c]) > 1e-9) {
                    all_zero = false;
                    break;
                }
            }
            if (all_zero and (@abs(rhs_x[r]) > 1e-6 or @abs(rhs_y[r]) > 1e-6)) {
                unreachable;
            }
        }

        var i: usize = rank;
        while (i > 0) {
            i -= 1;
            const col = pivot_cols[i];
            var sum_x = rhs_x[i];
            var sum_y = rhs_y[i];
            for (col + 1..nvars) |c| {
                if (sol_x[c]) |v| sum_x -= mat[i * nvars + c] * v;
                if (sol_y[c]) |v| sum_y -= mat[i * nvars + c] * v;
            }
            const pv = mat[i * nvars + col];
            sol_x[col] = sum_x / pv;
            sol_y[col] = sum_y / pv;
        }
    }
};
