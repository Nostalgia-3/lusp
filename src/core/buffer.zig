const std = @import("std");

const MIN_STRING_SIZE = 16;

fn get_str_size(len: usize) usize {
    if (len < MIN_STRING_SIZE) return MIN_STRING_SIZE;

    var size = @as(usize, 1) << std.math.log2_int(usize, len - 1) + 1;

    if (size < MIN_STRING_SIZE) size = MIN_STRING_SIZE;

    return size;
}

pub const Error = error{OutOfBounds};

pub const String = struct {
    /// **INTERNAL** allocator, used to allocate/reallocate data
    alloc: std.mem.Allocator,

    /// **INTERNAL** data buffer used for storing data -- length of this buffer
    /// is calculated as the log2_ceil of `.cursize`, and as such shouldn't be
    /// used; instead use `.contents()`
    data: []u8,

    /// **INTERNAL** the actual size of the string; this is used by
    /// `.contents()` as the slice length
    cursize: usize,

    fn resize(self: *String, newsize: usize) !void {
        const newdata = try self.alloc.realloc(self.data, newsize);

        self.data = newdata;
    }

    /// Initialize a new string; start is copied into an internal allocated
    /// buffer; destroy using `.deinit()`.
    pub fn init(allocator: std.mem.Allocator, start: []const u8) !String {
        // Size of data buffer
        const starting_size = get_str_size(start.len);

        const st = String{
            .alloc = allocator,
            .data = try allocator.alloc(u8, starting_size),
            .cursize = start.len,
        };

        std.mem.copyForwards(u8, st.data, start);

        return st;
    }

    pub fn deinit(self: *const String) void {
        self.alloc.free(self.data);
    }

    pub fn append(self: *String, st: []const u8) !void {
        if (self.cursize + st.len > self.data.len) {
            try self.resize(get_str_size(self.cursize + st.len));
        }

        std.mem.copyForwards(u8, self.data[self.cursize..], st);
        self.cursize += st.len;
    }

    pub fn pop_back(self: *String) !void {
        if (self.cursize == 0) return;

        self.cursize -= 1;
        try self.resize(get_str_size(self.cursize));
    }

    pub fn splice(self: *String, start: usize, len: usize) !String {
        if (start > self.cursize) return Error.OutOfBounds;

        const end = if (len <= 0) self.cursize else start + len;
        const sliced_text = self.data[start..end];
        const cloned_string = try String.init(self.alloc, sliced_text);

        // std.debug.print("{} -> {} (raw = \"{s}\", cloned = \"{s}\", len = {})\n", .{
        //     start,
        //     end,
        //     sliced_text,
        //     cloned_string.contents(),
        //     len,
        // });

        std.mem.copyForwards(u8, self.data[start..], self.data[end..]);

        self.cursize -= end - start;
        try self.resize(get_str_size(self.cursize));

        return cloned_string;
    }

    pub fn insert(self: *String, st: []const u8, index: usize) !void {
        if (self.cursize + st.len > self.data.len) {
            try self.resize(get_str_size(self.cursize + st.len));
        }

        var ind = index;
        if (ind > self.cursize) ind = self.cursize;

        std.mem.copyBackwards(u8, self.data[ind + st.len ..], self.data[ind..self.cursize]);
        std.mem.copyForwards(u8, self.data[ind..], st);
        self.cursize += st.len;
    }

    pub fn update(self: *String, st: []u8) void {
        if (st.len > self.data.len) {
            try self.resize(get_str_size(st.len));
        }

        @memcpy(self.data, st);
    }

    /// Returns the size of the string in __bytes__, not characters
    pub fn size(self: *const String) usize {
        return self.cursize;
    }

    /// Return a pointer to the contents of the string
    pub fn contents(self: *const String) []const u8 {
        return self.data[0..self.cursize];
    }
};

pub const Pos = struct {
    x: usize,
    y: usize,
};

pub const Buffer = struct {
    allocator: std.mem.Allocator,
    lines: std.ArrayList(String),
    pos: Pos,
    sel_end: Pos,
    is_selected: bool,
    col_x: usize,

    /// Remove a line at the specified index
    fn remove_line(self: *Buffer, index: usize) !void {
        self.lines.orderedRemove(index).deinit();
    }

    pub fn init(allocator: std.mem.Allocator, content: []const []const u8) !Buffer {
        var buf = Buffer{
            .allocator = allocator,
            .lines = std.ArrayList(String).init(allocator),
            .pos = Pos{
                .x = 0,
                .y = 0,
            },

            .sel_end = Pos{
                .x = 0,
                .y = 0,
            },

            .is_selected = false,
            .col_x = 0,
        };

        if (content.len == 0) {
            try buf.lines.append(try String.init(allocator, ""));
        } else {
            for (content) |line| {
                try buf.lines.append(try String.init(allocator, line));
            }
        }

        return buf;
    }

    pub fn deinit(self: *const Buffer) void {
        for (self.lines.items) |item| {
            item.deinit();
        }

        self.lines.deinit();
    }

    /// Place a string slice at the current cursor position
    pub fn put_slice(self: *Buffer, st: []const u8) !void {
        var string = &self.lines.items[self.pos.y];

        if (self.pos.x == string.size()) {
            try string.append(st);
        } else {
            try string.insert(st, self.pos.x);
        }

        self.pos.x += st.len;
        self.col_x = self.pos.x;
    }

    /// Insert a newline at the current cursor position
    pub fn newline(self: *Buffer) !void {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        const line = &self.lines.items[self.pos.y];
        const cutoff = try line.splice(self.pos.x, line.size() - self.pos.x);

        self.pos.x = 0;
        self.pos.y += 1;

        try self.lines.insert(self.pos.y, cutoff);
    }

    /// Delete the character behind the current cursor position; returns false
    /// if delchar failed to delete a character
    pub fn delchar(self: *Buffer) !bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        const line = &self.lines.items[self.pos.y];
        var newx: usize = 0;

        if (self.pos.x == 0) {
            if (self.pos.y == 0) return false;

            const prev_line = &self.lines.items[self.pos.y - 1];
            newx = prev_line.size();

            try prev_line.append(line.contents());
            try self.remove_line(self.pos.y);
            self.pos.y -= 1;
        } else if (self.pos.x == line.size()) {
            try line.pop_back();
            newx = self.pos.x - 1;
        } else {
            (try line.splice(self.pos.x - 1, 1)).deinit();
            newx = self.pos.x - 1;
        }

        self.pos.x = newx;
        self.col_x = self.pos.x;

        return true;
    }

    /// Delete the character in front of the current cursor position; returns
    /// false if delchar failed to delete a character, otherwise returns true
    pub fn delchar_forward(self: *const Buffer) bool {
        _ = self;
    }

    /// Start a selection at the current position; returns false if already
    /// selecting text, otherwise returns true
    pub fn select_start(self: *const Buffer) bool {
        _ = self;
    }

    /// End a selection
    pub fn select_end(self: *const Buffer) void {
        _ = self;
    }

    pub fn cur_right(self: *Buffer, count: u32) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        var line = &self.lines.items[self.pos.y];

        defer self.col_x = self.pos.x;

        for (0..count) |i| {
            _ = i;

            self.pos.x += 1;

            if (self.pos.x > line.size()) {
                if (self.pos.y + 1 >= self.lines.items.len) {
                    self.pos.x -= 1;
                    return false;
                }

                self.pos.x = 0;
                self.pos.y += 1;
            }
        }

        return true;
    }

    pub fn cur_left(self: *Buffer, count: u32) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        defer self.col_x = self.pos.x;

        for (0..count) |i| {
            _ = i;

            if (self.pos.x == 0) {
                if (self.pos.y == 0) {
                    return false;
                }

                self.pos.y -= 1;
                self.pos.x = self.lines.items[self.pos.y].size();
            } else {
                self.pos.x -= 1;
            }
        }

        return true;
    }

    pub fn cur_up(self: *Buffer, count: u32) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        for (0..count) |i| {
            _ = i;

            if (self.pos.y == 0) {
                self.pos.x = 0;
                return false;
            } else {
                self.pos.y -= 1;

                var line = &self.lines.items[self.pos.y];

                if ((line.size() == 0) or (self.col_x >= line.size() - 1)) {
                    self.pos.x = line.size();
                } else {
                    self.pos.x = self.col_x;
                }
            }
        }

        return true;
    }

    pub fn cur_down(self: *Buffer, count: u32) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        for (0..count) |i| {
            _ = i;

            self.pos.y += 1;

            if (self.pos.y >= self.lines.items.len) {
                self.pos.y -= 1;
                self.pos.x = self.lines.items[self.pos.y].size();
                return false;
            } else {
                var line = &self.lines.items[self.pos.y];

                if ((line.size() == 0) or (self.col_x >= line.size())) {
                    self.pos.x = line.size();
                } else {
                    self.pos.x = self.col_x;
                }
            }
        }

        return true;
    }

    pub fn home(self: *Buffer) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        var line = &self.lines.items[self.pos.y].contents();
        var indent_end = line.size();

        for (0..line.size()) |i| {
            if (line[i] == '\t' or line[i] == ' ') continue;

            indent_end = i;
            break;
        }

        if (self.pos.x == indent_end) {
            self.pos.x = 0;
        } else {
            // Go to the end of the indent block at the beginning of the line
            self.pos.x = indent_end;
        }
    }

    pub fn end(self: *Buffer) bool {
        if (self.pos.y >= self.lines.items.len) {
            self.pos.y = self.lines.items.len - 1;
        }

        self.pos.x = self.lines.items[self.pos.y].size();
    }

    pub fn goto_pos(self: *const Buffer, pos: *Pos) bool {
        _ = self;
        _ = pos;
    }
};
