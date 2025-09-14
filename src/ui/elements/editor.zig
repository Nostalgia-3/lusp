const std = @import("std");
const draw = @import("../../core/renderer.zig");

const buffer = @import("../../core/buffer.zig");
const ui = @import("../ui.zig");

pub const IntBufferContainer = struct {
    /// The buffer to render by the buffer container
    buffer: ?*buffer.Buffer,

    /// The current tick of the cursor "animation"
    cursor_tick: u64,
    show_cursor: bool,

    /// Reset the cursor ticks and show it
    pub fn reset_cursor(self: *IntBufferContainer) void {
        self.cursor_tick = draw.get_ticks();
        self.show_cursor = true;
    }
};

/// Container to render a buffer
pub const BufferContainer = struct {
    pub fn init(self: *ui.Element) !void {
        const d = try self.allocator.create(IntBufferContainer);

        d.* = .{
            .buffer = null,
            .cursor_tick = draw.get_ticks(),
            .show_cursor = true,
        };

        self.internal = d;
    }

    pub fn deinit(el: *ui.Element) !void {
        el.allocator.destroy(el.internal);
    }

    pub fn custom(el: *ui.Element, id: u32, args: *anyopaque) !void {
        const data: *IntBufferContainer = @alignCast(@ptrCast(el.internal));

        std.debug.print("custom({}) = {*}\n", .{ id, args });

        switch (id) {
            0 => {
                // UPDATE_BUFFER
                data.buffer = @alignCast(@ptrCast(args));
            },
            else => {},
        }
    }

    pub fn render(self: *ui.Element) !void {
        const rend = self.rend;
        const size = self.size;
        const font = &rend.debug_font;
        const char_width = @as(usize, @intCast(font.char_width));
        const char_height = @as(usize, @intCast(font.char_height));

        const data: *IntBufferContainer = @alignCast(@ptrCast(self.internal));

        rend.fill_rect(
            size.x,
            size.y,
            size.w,
            size.h,
            draw.Color{ 22, 25, 29, 255 },
        );

        if (data.buffer == null) {
            const measure = font.measure("No connected buffer");

            try rend.draw_text(
                "No connected buffer",
                font,
                size.x + (size.w - measure.w) / 2,
                size.y + (size.h - measure.h) / 2,
                draw.Color{ 171, 178, 191, 255 },
            );

            return;
        }

        var numbuf: [32]u8 = undefined;
        const buff = data.buffer.?;

        for (buff.lines.items, 0..) |*item, i| {
            var numcolor = draw.Color{ 102, 104, 96, 255 };

            if (i == buff.pos.y) {
                numcolor = draw.Color{ 171, 173, 181, 255 };

                rend.fill_rect(
                    size.x + (4 * char_width + 10),
                    size.y + i * char_height,
                    size.w - (4 * char_width + 10),
                    char_height,
                    draw.Color{ 44, 49, 60, 255 },
                );
            }

            try rend.draw_text(
                std.fmt.bufPrintIntToSlice(
                    &numbuf,
                    i + 1,
                    10,
                    .lower,
                    .{ .width = 4 },
                ),
                font,
                size.x,
                size.y + i * char_height,
                numcolor,
            );

            try rend.draw_text(
                item.contents(),
                font,
                size.x + 4 * char_width + 10,
                size.y + i * char_height,
                draw.Color{ 255, 255, 255, 255 },
            );
        }

        const time = draw.get_ticks();
        if (time - data.cursor_tick >= 500) {
            data.show_cursor = !data.show_cursor;
            data.cursor_tick = time;
        }

        if (data.show_cursor) {
            rend.fill_rect(
                size.x + (4 * char_width + 10) + (buff.pos.x * char_width),
                size.y + (buff.pos.y * char_height),
                2,
                char_height,
                draw.Color{ 82, 138, 254, 255 },
            );
        }
    }

    pub fn text_enter(self: *ui.Element, text: []u8) !void {
        const data: *IntBufferContainer = @alignCast(@ptrCast(self.internal));

        if (data.buffer != null) {
            try data.buffer.?.put_slice(text);
        }
    }

    pub fn key_enter(self: *ui.Element, key: i32, modifiers: u16) !void {
        const data: *IntBufferContainer = @alignCast(@ptrCast(self.internal));
        if (data.buffer == null) return;

        const buff = data.buffer.?;

        _ = modifiers;

        switch (key) {
            0x0000_0008 => { // backspace
                if (try buff.delchar()) {
                    data.reset_cursor();
                }
            },

            '\r' => { // newline
                try buff.newline();
            },

            0x4000_004F => { // right arrow
                if (buff.cur_right(1)) {
                    data.reset_cursor();
                }
            },

            0x4000_0050 => { // left arrow
                if (buff.cur_left(1)) {
                    data.reset_cursor();
                }
            },

            0x4000_0051 => { // down arrow
                if (buff.cur_down(1)) {
                    data.reset_cursor();
                }
            },

            0x4000_0052 => { // up arrow
                if (buff.cur_up(1)) {
                    data.reset_cursor();
                }
            },

            else => {
                std.debug.print("unhandled keycode = {}\n", .{key});
            },
        }
    }

    pub fn create(
        allocator: std.mem.Allocator,
        rend: *draw.Renderer,
    ) !ui.Element {
        return try ui.Element.init(
            .{
                .init = init,
                .render = render,
                .custom = custom,
                .text_enter = text_enter,
                .key_enter = key_enter,
            },
            allocator,
            rend,
        );
    }
};
