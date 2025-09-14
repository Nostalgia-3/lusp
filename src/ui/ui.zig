const std = @import("std");
const draw = @import("../core/renderer.zig");

pub const Element = struct {
    size: draw.Rect,
    allocator: std.mem.Allocator,
    rend: *draw.Renderer,

    internal: ?*anyopaque,
    vtable: Element.Vtable,

    pub fn init(
        vtable: Element.Vtable,
        allocator: std.mem.Allocator,
        rend: *draw.Renderer,
    ) !Element {
        var el = Element{
            .size = draw.Rect{
                .x = 0,
                .y = 0,
                .w = 0,
                .h = 0,
            },
            .allocator = allocator,
            .rend = rend,
            .internal = null,
            .vtable = vtable,
        };

        if (el.vtable.init != null) {
            try el.vtable.init.?(&el);
        }

        return el;
    }

    pub fn deinit(self: *Element) void {
        if (self.vtable.deinit != null) {
            self.vtable.deinit.?(self) catch {
                unreachable;
            };
        }
    }

    pub fn text_enter(self: *Element, text: []u8) !void {
        if (self.vtable.text_enter != null) {
            try self.vtable.text_enter.?(self, text);
        }
    }

    pub fn key_enter(self: *Element, key: i32, modifiers: u16) !void {
        if (self.vtable.key_enter != null) {
            try self.vtable.key_enter.?(self, key, modifiers);
        }
    }

    pub fn mouse_move(self: *Element, x: u32, y: u32) !void {
        if (self.vtable.mouse_move != null) {
            try self.vtable.mouse_move.?(self, x, y);
        }
    }

    pub fn mouse_click(self: *Element, x: u32, y: u32, button: u32) !void {
        if (self.vtable.mouse_click != null) {
            try self.vtable.mouse_click.?(self, x, y, button);
        }
    }

    pub fn mouse_scroll(self: *Element, x: u32, y: u32) !void {
        if (self.vtable.mouse_scroll != null) {
            try self.vtable.mouse_scroll.?(self, x, y);
        }
    }

    pub fn render(self: *Element) !void {
        if (self.vtable.render != null) {
            try self.vtable.render.?(self);
        }
    }

    pub fn custom(self: *Element, id: u32, args: *anyopaque) !void {
        if (self.vtable.custom != null) {
            try self.vtable.custom.?(self, id, args);
        }
    }

    pub fn position(self: *Element, size: draw.Rect) void {
        self.size = size;
    }

    /// Container for all methods an element should need access too
    const Vtable = struct {
        init: ?*const fn (el: *Element) anyerror!void = null,
        deinit: ?*const fn (el: *Element) anyerror!void = null,
        text_enter: ?*const fn (el: *Element, text: []u8) anyerror!void = null,
        key_enter: ?*const fn (el: *Element, key: i32, modifiers: u16) anyerror!void = null,
        mouse_move: ?*const fn (el: *Element, x: u32, y: u32) anyerror!void = null,
        mouse_click: ?*const fn (el: *Element, x: u32, y: u32, button: u32) anyerror!void = null,
        mouse_scroll: ?*const fn (el: *Element, x: u32, y: u32) anyerror!void = null,
        render: ?*const fn (el: *Element) anyerror!void = null,
        custom: ?*const fn (el: *Element, id: u32, args: *anyopaque) anyerror!void = null,
    };
};

pub const BufferContainer = @import("elements/editor.zig").BufferContainer;
