-- Print-only: reach stage select, wait 2 s, and report how much of the screen is near-white.
-- The original screen is mostly dark blue/grey; a broken draw routine leaves it white.
local W = emu.memType.snesWorkRam
local frame, t0 = 0, nil
local function r(a) return emu.read(a, W) end
emu.addEventCallback(function()
  local inp = {}
  if not t0 and frame % 90 < 8 and frame > 200 then inp.start = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if not t0 and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then t0 = frame end
  if t0 and frame - t0 == 120 then
    local buf, white = emu.getScreenBuffer(), 0
    for i = 1, #buf do
      local p = buf[i]
      if ((p >> 16) & 0xFF) > 0xE0 and ((p >> 8) & 0xFF) > 0xE0 and (p & 0xFF) > 0xE0 then white = white + 1 end
    end
    print(string.format("SCREEN white=%d of %d", white, #buf))
    emu.stop(0)
  end
  if frame > 6000 then print("SCREEN timeout"); emu.stop(1) end
end, emu.eventType.endFrame)
