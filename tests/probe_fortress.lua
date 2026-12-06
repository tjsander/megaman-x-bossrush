-- Print-only probe: pick a stage-select cell with a forced checkpoint and trace what happens.
-- Template values CELL_X, CELL_Y, FORCE_CP, FORCE_STAGE are filled in by the caller (FORCE_STAGE 0 = keep).
local W = emu.memType.snesWorkRam
local frame, phase, t0, last, forced = 0, "boot", 0, "", false
local function r(a) return emu.read(a, W) end
emu.addMemoryCallback(function(a, v)
  local s = emu.getState()
  if (a & 0xFFFF) == 0x1F81 and s["cpu.pc"] == 0x9960 + 0 then forced = "pending" end
end, emu.callbackType.write, 0x1F81, 0x1F81, emu.cpuType.snes, W)
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if phase == "pick" and frame - t0 >= 10 and frame - t0 < 16 then inp.b = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if forced == "pending" then
    if FORCE_CP >= 0 then emu.write(0x1F81, FORCE_CP, W) end
    forced = true
  end
  if phase == "boot" and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then
    emu.write(0x1E4C, CELL_X, W); emu.write(0x1E4F, CELL_Y, W)
    phase = "pick"; t0 = frame
  elseif phase == "pick" then
    if FORCE_STAGE > 0 and r(0x1E49) == 6 and r(0x1F7A) ~= FORCE_STAGE then emu.write(0x1F7A, FORCE_STAGE, W) end
    local s = string.format("D2=%02X D3=%02X D4=%02X st=%02X cp=%02X 7B=%02X 7C=%02X 7D=%02X", r(0xD2), r(0xD3), r(0xD4), r(0x1F7A), r(0x1F81), r(0x1F7B), r(0x1F7C), r(0x1F7D))
    if s ~= last then print(string.format("t=%d %s x=%04X", frame - t0, s, r(0x0BAD) | (r(0x0BAE) << 8))); last = s end
    if frame - t0 > 2500 then emu.stop(0) end
  end
  if frame > 8000 then emu.stop(1) end
end, emu.eventType.endFrame)
