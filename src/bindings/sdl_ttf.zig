//! Bindings for SDL2_ttf; copied and modified slightly from https://github.com/ikskuh/SDL.zig/
//! ```txt
//! Copyright (c) 2019 Felix Queißner
//! Permission is hereby granted, free of charge, to any person obtaining a copy
//! of this software and associated documentation files (the "Software"), to deal
//! in the Software without restriction, including without limitation the rights
//! to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//! copies of the Software, and to permit persons to whom the Software is
//! furnished to do so, subject to the following conditions:
//!
//! The above copyright notice and this permission notice shall be included in all
//! copies or substantial portions of the Software.
//!
//! THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//! IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//! FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//! AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//! LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//! OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//! SOFTWARE.
//! ```

const sdl = @import("sdl.zig");

pub const TTF_STYLE_NORMAL: c_int = 0x00;
pub const TTF_STYLE_BOLD: c_int = 0x01;
pub const TTF_STYLE_ITALIC: c_int = 0x02;
pub const TTF_STYLE_UNDERLINE: c_int = 0x04;

pub const TTF_Font = opaque {};

pub extern fn TTF_Init() c_int;
pub extern fn TTF_WasInit() c_int;
pub extern fn TTF_Quit() void;

pub const TTF_GetError = sdl.SDL_GetError;
pub const TTF_SetError = sdl.SDL_SetError;

pub extern fn TTF_OpenFont(file: [*c]const u8, point_size: c_int) ?*TTF_Font;
pub extern fn TTF_OpenFontRW(src: *sdl.SDL_RWops, free_src: c_int, point_size: c_int) ?*TTF_Font;
pub extern fn TTF_CloseFont(font: *TTF_Font) void;

pub extern fn TTF_GetFontStyle(font: *TTF_Font) c_int;
pub extern fn TTF_SetFontStyle(font: *TTF_Font, style: c_int) void;
pub extern fn TTF_SetFontSize(font: *TTF_Font, point_size: c_int) void;
pub extern fn TTF_FontHeight(font: *TTF_Font) c_int;

pub extern fn TTF_SizeText(font: *TTF_Font, text: [*c]const u8, width: ?*c_int, height: ?*c_int) c_int;

pub extern fn TTF_RenderText_Solid(font: *TTF_Font, text: [*c]const u8, foreground: sdl.SDL_Color) ?*sdl.SDL_Surface;

pub extern fn TTF_RenderText_Shaded(
    font: *TTF_Font,
    text: [*c]const u8,
    foreground: sdl.SDL_Color,
    background: sdl.SDL_Color,
) ?*sdl.SDL_Surface;

pub extern fn TTF_RenderText_Blended(
    font: *TTF_Font,
    text: [*c]const u8,
    foreground: sdl.SDL_Color,
) ?*sdl.SDL_Surface;

pub extern fn TTF_RenderText_Blended_Wrapped(
    font: *TTF_Font,
    text: [*c]const u8,
    foreground: sdl.SDL_Color,
    wrap_length: u32,
) ?*sdl.SDL_Surface;

pub extern fn TTF_RenderUTF8_Blended(
    font: *TTF_Font,
    text: [*c]const u8,
    fg: sdl.SDL_Color,
) ?*sdl.SDL_Surface;
