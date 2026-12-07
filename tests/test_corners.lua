-- Print-only: corner art on stage select. Prints the three corners' tiles from sprite VRAM (as packed rows,
-- for run_tests.py to compare with out/corners_packed.bin), the corner sprites' Y positions on stage select,
-- and again once a stage has started (they must be hidden, Y = $E0).
local W = emu.memType.snesWorkRam
local V = emu.memType.snesVideoRam
local frame, phase, t0 = 0, "boot", 0
local function r(a) return emu.read(a, W) end
local function ys() local t = {} for i = 96, 122 do t[#t+1] = string.format("%02X", r(0x0700 + 4*i + 1)) end return table.concat(t) end
local starts = {0x7000, 0x7060, 0x7600}
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if phase == "pick" and frame - t0 >= 10 and frame - t0 < 16 then inp.b = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if phase == "boot" and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then phase = "select"; t0 = frame
  elseif phase == "select" and frame - t0 == 90 then
    local h = {}
    for _, base in ipairs(starts) do
      for row = 0, 5 do
        local a = (base + row * 0x100) * 2
        for i = 0, 191 do h[#h+1] = string.format("%02x", emu.read(a + i, V)) end
      end
    end
    print("CORNERTILES " .. table.concat(h))
    print("CORNERYS select " .. ys())
    emu.write(0x1E4C, 1, W); emu.write(0x1E4F, 0, W); phase = "pick"; t0 = frame
  elseif phase == "pick" and r(0xD2) == 4 and r(0xD3) == 4 and frame - t0 > 30 then phase = "stage"; t0 = frame
  elseif phase == "stage" and frame - t0 == 60 then
    print("CORNERYS stage " .. ys()); emu.stop(0)
  end
  if frame > 5000 then print("CORNERYS timeout"); emu.stop(1) end
end, emu.eventType.endFrame)
