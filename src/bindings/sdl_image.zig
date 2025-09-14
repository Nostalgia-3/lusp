//! Bindings for SDL2_image; copied and modified slightly from https://github.com/ikskuh/SDL.zig/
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

pub const IMG_INIT_JPG: c_int = 1;
pub const IMG_INIT_PNG: c_int = 2;
pub const IMG_INIT_TIF: c_int = 4;
pub const IMG_INIT_WEBP: c_int = 8;

pub extern fn IMG_Init(flags: c_int) c_int;
pub extern fn IMG_Quit() void;

pub extern fn IMG_LoadTexture(renderer: ?*sdl.SDL_Renderer, file: [*c]const u8) ?*sdl.SDL_Texture;
pub extern fn IMG_Load(file: [*:0]const u8) ?*sdl.SDL_Surface;

pub extern fn IMG_LoadTyped_RW(rw: *sdl.SDL_RWops, freesrc: c_int, type: [*:0]const u8) ?*sdl.SDL_Surface;
pub extern fn IMG_Load_RW(rw: *sdl.SDL_RWops, freesrc: c_int) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadBMP_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadCUR_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadGIF_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadICO_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadJPG_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadLBM_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadPCX_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadPNG_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadPNM_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadTGA_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadTIF_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadXCF_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadXPM_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;
pub extern fn IMG_LoadXV_RW(rw: *sdl.SDL_RWops) ?*sdl.SDL_Surface;

pub const IMG_SetError = sdl.SDL_SetError;
pub const IMG_GetError = sdl.SDL_GetError;
