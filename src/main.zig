const std = @import("std");

const draw = @import("core/renderer.zig");
const buffer = @import("core/buffer.zig");

const ui = @import("ui/ui.zig");

pub fn main() !void {
    var gpa = std.heap.DebugAllocator(.{}){};
    const allocator = gpa.allocator();

    try draw.init(.{ .video = true, .audio = true });
    defer draw.quit();

    var win = try draw.Window.init(.{
        .title = "Lusp",
        .w = 1024,
        .h = 576,
        .resizable = true,
    });
    defer win.destroy();

    var rend = try draw.Renderer.init(allocator, &win, 0);
    defer rend.destroy();

    var buf = try buffer.Buffer.init(allocator, &.{});
    defer buf.deinit();

    var ex = try ui.BufferContainer.create(allocator, &rend);
    defer ex.deinit();

    try ex.custom(0, &buf);

    var running = true;
    while (running) {
        var ev: draw.SDL_Event = undefined;

        while (draw.poll_event(&ev)) {
            switch (@as(draw.Events, @enumFromInt(ev.type))) {
                draw.Events.quit => {
                    running = false;
                },

                draw.Events.text_input => {
                    const text: [:0]u8 = std.mem.span(@as([*:0]u8, @ptrCast(&ev.text.text)));
                    try ex.text_enter(text);
                },

                draw.Events.keydown => {
                    try ex.key_enter(ev.key.keysym.sym, ev.key.keysym.mod);
                },

                else => {},
            }
        }

        if (!running) break;

        const size = win.get_size();

        try rend.new_frame();
        rend.clear(draw.Color{ 255, 0, 255, 255 });

        ex.position(draw.Rect{ .x = 0, .y = 0, .w = size.w, .h = size.h });
        try ex.render();

        rend.present();

        const time_until = draw.get_ticks() + 16;
        var cur = draw.get_ticks();
        while (cur < time_until) {
            cur = draw.get_ticks();
        }
    }
}
