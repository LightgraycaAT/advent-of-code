test "example_input_1" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_1_inner(gpa, &reader);
    try std.testing.expectEqual(result, 3545);
}

test "example_input_2" {
    const gpa = std.testing.allocator;
    var reader = std.Io.Reader.fixed(EXAMPLE_INPUT);
    const result = try solve_2_inner(gpa, &reader);
    // @todo: implement here
    try std.testing.expectEqual(result, 40);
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
const CompareOp = enum { lt, gt };

const Inteager = i64;

fn solve_1_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !i64 {
    _ = gpa;
    var result: i64 = 2026;
    while (try input.takeDelimiter('\n')) |line| {
        var line_spliter = std.mem.splitAny(u8, line, " ");
        // acc
        _ = line_spliter.next();
        // =
        _ = line_spliter.next();
        const arg1 = line_spliter.next().?;
        const arg1_num = if (std.mem.eql(u8, arg1, "acc")) result else try std.fmt.parseInt(i64, arg1, 10);
        // +/-
        const op: i64 = if (line_spliter.next().?[0] == '+') 1 else -1;
        const arg2 = line_spliter.next().?;
        const arg2_num = if (std.mem.eql(u8, arg2, "acc")) result else try std.fmt.parseInt(i64, arg2, 10);
        // if
        if (line_spliter.next() != null) {
            // acc
            _ = line_spliter.next();
            const condition: CompareOp = if (line_spliter.next().?[0] == '>') .gt else .lt;
            const arg3 = line_spliter.next().?;
            const arg3_num = try std.fmt.parseInt(i64, arg3, 10);
            switch (condition) {
                .gt => {
                    if (result > arg3_num) {
                        result = arg1_num + op * arg2_num;
                    }
                },
                .lt => {
                    if (result < arg3_num) {
                        result = arg1_num + op * arg2_num;
                    }
                },
            }
        } else {
            result = arg1_num + op * arg2_num;
        }
    }
    return result;
}
const AlgebraOp = enum { plus, minus };

const Direct = struct {
    first_is_result: bool,
    op: AlgebraOp,
    inst: Inteager,
};

const IfStatement = struct {
    op: CompareOp,
    inst: Inteager,
};

const Expr = union(enum) {
    condition: struct {
        if_statement: IfStatement,
        direct: Direct,
    },
    direct: Direct,
};
const Range = struct {
    low: i64,
    high: i64,
};

fn range_transform(direct: Direct, range: Range) Range {
    if (direct.first_is_result) {
        return switch (direct.op) {
            .plus => .{ .low = range.low - direct.inst, .high = range.high - direct.inst },
            .minus => .{ .low = range.low + direct.inst, .high = range.high + direct.inst },
        };
    } else {
        return switch (direct.op) {
            .plus => .{ .low = range.low - direct.inst, .high = range.high - direct.inst },
            .minus => .{ .low = direct.inst - range.high, .high = direct.inst - range.low },
        };
    }
}

inline fn get_valid(if_statement: IfStatement, origin: Range, comptime expected: bool) ?Range {
    if (expected) {
        switch (if_statement.op) {
            .gt => {
                if (if_statement.inst >= origin.high) {
                    return null;
                } else if (if_statement.inst < origin.low) {
                    return origin;
                } else {
                    return .{ .low = if_statement.inst + 1, .high = origin.high };
                }
            },
            .lt => {
                if (if_statement.inst > origin.high) {
                    return origin;
                } else if (if_statement.inst <= origin.low) {
                    return null;
                } else {
                    return .{ .low = origin.low, .high = if_statement.inst - 1 };
                }
            },
        }
    } else {
        switch (if_statement.op) {
            .gt => {
                if (if_statement.inst < origin.low) {
                    return null;
                } else if (if_statement.inst >= origin.high) {
                    return origin;
                } else {
                    return .{ .low = origin.low, .high = if_statement.inst };
                }
            },
            .lt => {
                if (if_statement.inst > origin.high) {
                    return null;
                } else if (if_statement.inst <= origin.low) {
                    return origin;
                } else {
                    return .{ .low = if_statement.inst, .high = origin.high };
                }
            },
        }
    }
}

fn less_than(_: void, a: Range, b: Range) bool {
    return a.low < b.low;
}

fn solve_2_inner(gpa: std.mem.Allocator, input: *std.Io.Reader) !u64 {
    var exprs = std.ArrayList(Expr).empty;
    defer exprs.deinit(gpa);
    while (try input.takeDelimiter('\n')) |line| {
        var line_spliter = std.mem.splitAny(u8, line, " ");
        _ = line_spliter.next();
        _ = line_spliter.next();
        const arg1 = line_spliter.next().?;
        const op: AlgebraOp = if (line_spliter.next().?[0] == '+') .plus else .minus;
        const arg2 = line_spliter.next().?;
        const first_is_result = std.mem.eql(u8, arg1, "acc");
        const direct: Direct = .{
            .first_is_result = first_is_result,
            .inst = try std.fmt.parseInt(Inteager, if (first_is_result) arg2 else arg1, 10),
            .op = op,
        };
        if (line_spliter.next() != null) {
            _ = line_spliter.next();
            const cmp_op: CompareOp = if (line_spliter.next().?[0] == '>') .gt else .lt;
            const arg3 = line_spliter.next().?;
            const condition: IfStatement = .{
                .op = cmp_op,
                .inst = try std.fmt.parseInt(Inteager, arg3, 10),
            };
            try exprs.append(gpa, .{ .condition = .{
                .if_statement = condition,
                .direct = direct,
            } });
        } else {
            try exprs.append(gpa, .{ .direct = direct });
        }
    }
    const expr_array = try exprs.toOwnedSlice(gpa);
    defer gpa.free(expr_array);

    var avaliable = std.ArrayList(Range).empty;
    defer avaliable.deinit(gpa);
    var next_avaliable = std.ArrayList(Range).empty;
    defer next_avaliable.deinit(gpa);
    try avaliable.append(gpa, .{ .low = 2026, .high = 2026 });

    for (0..expr_array.len) |i| {
        const expr = expr_array[expr_array.len - 1 - i];
        for (avaliable.items) |range| {
            switch (expr) {
                .direct => |direct| {
                    try next_avaliable.append(gpa, range_transform(direct, range));
                },
                .condition => |condition| {
                    const origin_true = range_transform(condition.direct, range);
                    if (get_valid(condition.if_statement, origin_true, true)) |r| {
                        try next_avaliable.append(gpa, r);
                    }
                    if (get_valid(condition.if_statement, range, false)) |r| {
                        try next_avaliable.append(gpa, r);
                    }
                },
            }
        }

        std.mem.sort(Range, next_avaliable.items, {}, less_than);
        avaliable.clearRetainingCapacity();
        for (next_avaliable.items) |r| {
            if (avaliable.items.len == 0) {
                try avaliable.append(gpa, r);
            } else {
                const last = &avaliable.items[avaliable.items.len - 1];
                // the key is that in the input (acc = (2T±1) - acc if acc >/< T) occors many time
                // and thus combining range instead of single num will significantly reduce the loop num
                if (r.low <= last.high + 1) {
                    if (r.high > last.high) last.high = r.high;
                } else {
                    try avaliable.append(gpa, r);
                }
            }
        }
        next_avaliable.clearRetainingCapacity();
    }

    var total: u64 = 0;
    for (avaliable.items) |r| {
        total += @intCast(r.high - r.low + 1);
    }
    return total;
}

fn back_calculate(direct: Direct, result: Inteager) Inteager {
    if (direct.first_is_result) {
        return switch (direct.op) {
            .plus => result - direct.inst,
            .minus => result + direct.inst,
        };
    } else {
        return switch (direct.op) {
            .plus => result - direct.inst,
            .minus => direct.inst - result,
        };
    }
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena;
    try solve_1(arena.allocator(), init.io);
    try solve_2(init.gpa, init.io);
}

const EXAMPLE_INPUT =
    \\acc = acc + 48 if acc < 460
    \\acc = 1538 - acc
    \\acc = 2109 - acc if acc > 1055
    \\acc = acc + 513
    \\acc = acc + -8 if acc > 1554
    \\acc = 3937 - acc
    \\acc = 4773 - acc if acc > 2385
    \\acc = acc + 1 if acc > 2380
    \\acc = 4765 - acc if acc < 2382
    \\acc = acc + -1 if acc < 2384
    \\acc = 4769 - acc if acc < 2385
    \\acc = acc + -359
;

const resource = "resource/2026/day11.txt";
const builtin = @import("builtin");
const std = @import("std");
