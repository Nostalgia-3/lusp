//! Utilities and renderer for SDL2

const std = @import("std");
const sdl = @import("../bindings/sdl.zig");

const String = @import("../core/buffer.zig").String;

pub const SDL_Event = sdl.SDL_Event;

pub const Error = error{
    FailedInitialization,
    FailedClipRect,
    FailedTexture,
    NoWindow,
    NoRenderer,
    NoFont,
};

/// Events
pub const Events = enum(u32) {
    audio_device_added = sdl.SDL_AUDIODEVICEADDED,
    audio_device_removed = sdl.SDL_AUDIODEVICEREMOVED,
    controller_axis_motion = sdl.SDL_CONTROLLERAXISMOTION,
    controller_button_down = sdl.SDL_CONTROLLERBUTTONDOWN,
    controller_button_up = sdl.SDL_CONTROLLERBUTTONUP,
    controller_device_added = sdl.SDL_CONTROLLERDEVICEADDED,
    controller_device_removed = sdl.SDL_CONTROLLERDEVICEREMOVED,
    controller_device_remapped = sdl.SDL_CONTROLLERDEVICEREMAPPED,
    dollar_gesture = sdl.SDL_DOLLARGESTURE,
    dollar_record = sdl.SDL_DOLLARRECORD,
    drop_file = sdl.SDL_DROPFILE,
    drop_text = sdl.SDL_DROPTEXT,
    drop_begin = sdl.SDL_DROPBEGIN,
    drop_complete = sdl.SDL_DROPCOMPLETE,
    finger_motion = sdl.SDL_FINGERMOTION,
    finger_down = sdl.SDL_FINGERDOWN,
    finger_up = sdl.SDL_FINGERUP,
    keydown = sdl.SDL_KEYDOWN,
    keyup = sdl.SDL_KEYUP,
    joy_axis_motion = sdl.SDL_JOYAXISMOTION,
    joy_ball_motion = sdl.SDL_JOYBALLMOTION,
    joy_hat_motion = sdl.SDL_JOYHATMOTION,
    joy_button_down = sdl.SDL_JOYBUTTONDOWN,
    joy_button_up = sdl.SDL_JOYBUTTONUP,
    joy_device_added = sdl.SDL_JOYDEVICEADDED,
    joy_device_removed = sdl.SDL_JOYDEVICEREMOVED,
    mouse_motion = sdl.SDL_MOUSEMOTION,
    mouse_button_down = sdl.SDL_MOUSEBUTTONDOWN,
    mouse_button_up = sdl.SDL_MOUSEBUTTONUP,
    mouse_wheel = sdl.SDL_MOUSEWHEEL,
    multi_gesture = sdl.SDL_MULTIGESTURE,
    quit = sdl.SDL_QUIT,
    sys_wm_event = sdl.SDL_SYSWMEVENT,
    text_editing = sdl.SDL_TEXTEDITING,
    text_input = sdl.SDL_TEXTINPUT,
    user_event = sdl.SDL_USEREVENT,
    window_event = sdl.SDL_WINDOWEVENT,
    _, // TODO: there are missing events; fix this
};

pub const InitFlags = struct {
    const this = @This();

    pub const everything = this{
        .timer = true,
        .audio = true,
        .video = true,
        .joystick = true,
        .haptic = true,
        .gamecontroller = true,
        .events = true,
        .sensor = true,
    };

    timer: bool = false,
    audio: bool = false,
    video: bool = false,
    joystick: bool = false,
    haptic: bool = false,
    gamecontroller: bool = false,
    events: bool = false,
    sensor: bool = false,

    pub fn to_u32(self: InitFlags) u32 {
        var f: u32 = 0;

        if (self.timer) f |= sdl.SDL_INIT_TIMER;
        if (self.audio) f |= sdl.SDL_INIT_AUDIO;
        if (self.video) f |= sdl.SDL_INIT_VIDEO;
        if (self.joystick) f |= sdl.SDL_INIT_JOYSTICK;
        if (self.haptic) f |= sdl.SDL_INIT_HAPTIC;
        if (self.gamecontroller) f |= sdl.SDL_INIT_GAMECONTROLLER;
        if (self.events) f |= sdl.SDL_INIT_EVENTS;
        if (self.sensor) f |= sdl.SDL_INIT_SENSOR;

        return f;
    }
};

pub const WindowArgs = struct {
    /// The title of the window
    title: [:0]const u8,
    x: c_int = sdl.SDL_WINDOWPOS_UNDEFINED,
    y: c_int = sdl.SDL_WINDOWPOS_UNDEFINED,
    w: c_int,
    h: c_int,

    resizable: bool = false,

    fn to_int(self: *const WindowArgs) u32 {
        var val: u32 = 0;

        if (self.resizable) val |= sdl.SDL_WINDOW_RESIZABLE;

        return val;
    }
};

/// Represents a size
pub const Size = struct { w: usize, h: usize };

/// Represents a rect
pub const Rect = struct {
    x: usize,
    y: usize,
    w: usize,
    h: usize,

    pub fn to_sdl_rect(self: *const Rect) sdl.SDL_Rect {
        return sdl.SDL_Rect{
            .x = @intCast(self.x),
            .y = @intCast(self.y),
            .w = @intCast(self.w),
            .h = @intCast(self.h),
        };
    }
};

/// Represents a color, in order of red, green, blue, and alpha.
pub const Color = struct { u8, u8, u8, u8 };

pub const Font = struct {
    font: *sdl.TTF_Font,
    char_width: usize,
    char_height: usize,

    pub fn init(path: [:0]const u8, pt_size: u32) !Font {
        const mn = sdl.TTF_OpenFont(path, @intCast(pt_size));
        if (mn == null) return Error.NoFont;

        var temp_width: c_int = 0;
        var temp_height: c_int = 0;

        if (sdl.TTF_SizeText(
            mn.?,
            "#",
            &temp_width,
            &temp_height,
        ) == -1) {
            std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
            return Error.NoFont;
        }

        return Font{
            .font = mn.?,
            .char_width = @intCast(temp_width),
            .char_height = @intCast(temp_height),
        };
    }

    pub fn measure(self: *const Font, st: [:0]const u8) Size {
        var w: c_int = 0;
        var h: c_int = 0;

        _ = sdl.TTF_SizeText(self.font, st, &w, &h);

        return Size{ .w = @intCast(w), .h = @intCast(h) };
    }
};

const Text = struct {
    allocator: std.mem.Allocator,
    content: [:0]u8,
    tex: ?*sdl.SDL_Texture,
    dirty: bool,
    size: Size,
    color: Color,
    used: bool,

    pub fn init(
        allocator: std.mem.Allocator,
        content: []const u8,
        color: Color,
    ) !Text {
        const text = Text{
            .allocator = allocator,
            .content = try allocator.dupeZ(u8, content),
            .tex = null,
            .dirty = true,
            .size = .{ .w = 0, .h = 0 },
            .color = color,
            .used = false,
        };

        return text;
    }

    pub fn deinit(self: *const Text) void {
        if (self.tex != null) {
            sdl.SDL_DestroyTexture(self.tex);
        }

        self.allocator.free(self.content);
    }

    pub fn update_color(self: *Text, color: Color) void {
        self.color = color;
        self.dirty = true;
    }

    pub fn rebuild(
        self: *Text,
        rend: *const Renderer,
        font: *const Font,
    ) !void {
        if (self.dirty) {
            if (self.tex != null) {
                sdl.SDL_DestroyTexture(self.tex);
            }

            const surf = sdl.TTF_RenderUTF8_Blended(
                font.font,
                self.content,
                sdl.SDL_Color{
                    .r = self.color[0],
                    .g = self.color[1],
                    .b = self.color[2],
                    .a = self.color[3],
                },
            );

            defer sdl.SDL_FreeSurface(surf);

            self.tex = sdl.SDL_CreateTextureFromSurface(rend.raw, surf);

            if (self.tex == null) {
                return Error.FailedTexture;
            }

            var temp_w: c_int = 0;
            var temp_h: c_int = 0;

            if (sdl.SDL_QueryTexture(
                self.tex,
                null,
                null,
                &temp_w,
                &temp_h,
            ) < 0) {
                std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
                return Error.FailedTexture;
            }

            self.size.w = @intCast(temp_w);
            self.size.h = @intCast(temp_h);

            self.dirty = false;
        }
    }
};

pub const Window = struct {
    raw: ?*sdl.SDL_Window,

    pub fn init(args: WindowArgs) Error!Window {
        const ptr = sdl.SDL_CreateWindow(
            args.title.ptr,
            args.x,
            args.y,
            args.w,
            args.h,
            args.to_int(),
        );

        if (ptr == null) return Error.NoWindow;

        return Window{
            .raw = ptr,
        };
    }

    pub fn get_size(self: *Window) Size {
        var w: c_int = 0;
        var h: c_int = 0;

        sdl.SDL_GetWindowSize(self.raw, &w, &h);

        return Size{ .w = @intCast(w), .h = @intCast(h) };
    }

    pub fn destroy(self: *const Window) void {
        if (self.raw != null) {
            sdl.SDL_DestroyWindow(self.raw);
        }
    }
};

pub const Renderer = struct {
    raw: ?*sdl.SDL_Renderer,
    text_cache: std.ArrayList(Text),
    allocator: std.mem.Allocator,
    debug_font: Font,

    pub fn init(
        allocator: std.mem.Allocator,
        window: *const Window,
        flags: u32,
    ) Error!Renderer {
        const ptr = sdl.SDL_CreateRenderer(window.raw, -1, flags);

        if (ptr == null) {
            return Error.NoRenderer;
        }

        _ = sdl.SDL_SetRenderDrawBlendMode(ptr, sdl.SDL_BLENDMODE_BLEND);

        return Renderer{
            .raw = ptr,
            .text_cache = std.ArrayList(Text).init(allocator),
            .allocator = allocator,
            .debug_font = try Font.init("resources/debug.ttf", 15),
        };
    }

    /// Starts a new frame, clearing any unused strings in the text cache
    pub fn new_frame(self: *Renderer) !void {
        for (self.text_cache.items, 0..) |*entry, i| {
            if (entry.used) {
                entry.used = false;
            } else {
                entry.deinit();
                _ = self.text_cache.swapRemove(i);
            }
        }
    }

    pub fn set_draw_color(self: *const Renderer, color: Color) void {
        _ = sdl.SDL_SetRenderDrawColor(
            self.raw,
            color[0],
            color[1],
            color[2],
            color[3],
        );
    }

    pub fn clear(self: *const Renderer, color: Color) void {
        self.set_draw_color(color);
        _ = sdl.SDL_RenderClear(self.raw);
    }

    pub fn fill_rect(
        self: *const Renderer,
        x: usize,
        y: usize,
        w: usize,
        h: usize,
        color: Color,
    ) void {
        self.set_draw_color(color);
        _ = sdl.SDL_RenderFillRect(self.raw, &sdl.SDL_Rect{
            .x = @intCast(x),
            .y = @intCast(y),
            .w = @intCast(w),
            .h = @intCast(h),
        });
    }

    pub fn draw_texture(
        self: *const Renderer,
        texture: *sdl.SDL_Texture,
        src: ?*const Rect,
        dest: ?*const Rect,
    ) !void {
        if (sdl.SDL_RenderCopy(
            self.raw,
            texture,
            if (src != null) &src.?.to_sdl_rect() else null,
            if (dest != null) &dest.?.to_sdl_rect() else null,
        ) < 0) {
            std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
            return Error.FailedTexture;
        }
    }

    pub fn draw_text(
        self: *Renderer,
        st: []const u8,
        font: *const Font,
        x: usize,
        y: usize,
        color: Color,
    ) !void {
        if (st.len == 0) return;

        for (self.text_cache.items) |*entry| {
            if (!std.mem.eql(u8, st, entry.content)) {
                continue;
            }

            entry.update_color(color);

            try entry.rebuild(self, font);
            entry.used = true;

            try self.draw_texture(
                entry.tex.?,
                null,
                &Rect{
                    .x = @intCast(x),
                    .y = @intCast(y),
                    .w = @intCast(entry.size.w),
                    .h = @intCast(entry.size.h),
                },
            );

            return;
        }

        var text = try Text.init(self.allocator, st, color);
        try text.rebuild(self, font);
        text.used = true;

        try self.draw_texture(
            text.tex.?,
            null,
            &Rect{
                .x = @intCast(x),
                .y = @intCast(y),
                .w = @intCast(text.size.w),
                .h = @intCast(text.size.h),
            },
        );

        try self.text_cache.append(text);
    }

    pub fn draw_rect(
        self: *const Renderer,
        x: u32,
        y: u32,
        w: u32,
        h: u32,
    ) void {
        _ = sdl.SDL_RenderDrawRect(self.raw, &sdl.SDL_Rect{
            .x = @intCast(x),
            .y = @intCast(y),
            .w = @intCast(w),
            .h = @intCast(h),
        });
    }

    pub fn draw_line(
        self: *const Renderer,
        x1: u32,
        y1: u32,
        x2: u32,
        y2: u32,
    ) void {
        _ = sdl.SDL_RenderDrawLine(
            self.raw,
            @intCast(x1),
            @intCast(y1),
            @intCast(x2),
            @intCast(y2),
        );
    }

    pub fn draw_linef(
        self: *const Renderer,
        x1: f32,
        y1: f32,
        x2: f32,
        y2: f32,
    ) void {
        _ = sdl.SDL_RenderDrawLineF(
            self.raw,
            @intCast(x1),
            @intCast(y1),
            @intCast(x2),
            @intCast(y2),
        );
    }

    pub fn draw_point(self: *const Renderer, x: f32, y: f32) void {
        _ = sdl.SDL_RenderDrawPoint(self.raw, @intCast(x), @intCast(y));
    }

    pub fn set_clip_rect(
        self: *const Renderer,
        x: u32,
        y: u32,
        w: u32,
        h: u32,
    ) !void {
        const res = sdl.SDL_RenderSetClipRect(self.raw, &sdl.SDL_Rect{
            .x = @intCast(x),
            .y = @intCast(y),
            .w = @intCast(w),
            .h = @intCast(h),
        });

        if (res < 0) {
            std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
            return Error.FailedClipRect;
        }
    }

    pub fn no_clip_rect(self: *const Renderer) !void {
        if (sdl.SDL_RenderSetClipRect(self.raw, null) < 0) {
            std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
            return Error.FailedClipRect;
        }
    }

    pub fn present(self: *const Renderer) void {
        sdl.SDL_RenderPresent(self.raw);
    }

    pub fn destroy(self: *const Renderer) void {
        if (self.raw != null) {
            sdl.SDL_DestroyRenderer(self.raw);
        }
    }
};

pub fn init(flags: InitFlags) !void {
    if (sdl.SDL_Init(flags.to_u32()) < 0) {
        std.debug.print("SDL error: {s}\n", .{sdl.SDL_GetError()});
        return Error.FailedInitialization;
    }

    if (sdl.TTF_Init() < 0) {
        std.debug.print("SDL.ttf error: {s}\n", .{sdl.SDL_GetError()});
        return Error.FailedInitialization;
    }
}

pub fn get_ticks() u64 {
    return sdl.SDL_GetTicks64();
}

pub fn poll_event(ev: *SDL_Event) bool {
    return sdl.SDL_PollEvent(ev) == 1;
}

pub fn quit() void {
    sdl.SDL_Quit();
}
