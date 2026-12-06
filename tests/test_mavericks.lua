-- Headless test (print-only). Boots the patched ROM, presses Start until stage select,
-- then for each stage-select cell: restore a savestate, place the cursor, press B, and
-- report the state once X is in the stage. tests/run_tests.py checks the output.
local W = emu.memType.snesWorkRam
local frame, phase, sel, cell, t0 = 0, "boot", nil, 0, 0
local cells = { {CELL_X, CELL_Y} }  -- filled in by run_tests.py
local function r(a) return emu.read(a, W) end
local function block()
  local t = {}
  for a = 0x1F80, 0x1F9C do t[#t+1] = string.format("%02X", r(a)) end
  return table.concat(t, " ")
end
local press = nil
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if press == "b" then inp.b = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if phase == "boot" then
    if r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then
      print("SELECT " .. block())
      phase = "next"
    elseif frame > 4000 then print("FAIL never reached stage select"); emu.stop(1) end
  elseif phase == "next" then
    cell = cell + 1
    if cell > #cells then print("DONE"); emu.stop(0); return end
    emu.write(0x1E4C, cells[cell][1], W); emu.write(0x1E4F, cells[cell][2], W)
    phase = "pick"; t0 = frame
  elseif phase == "pick" then
    local t = frame - t0
    press = (t >= 10 and t < 16) and "b" or nil
    if r(0xD2) == 4 and r(0xD3) == 4 and t > 30 then phase = "settle"; t0 = frame end
    if t > 1500 then print(string.format("CELL %d,%d no-stage stage=%02X ss=%02X", cells[cell][1], cells[cell][2], r(0x1F7A), r(0x1E49))); phase = "next" end
  elseif phase == "settle" then
    if frame - t0 == 120 then
      print(string.format("CELL %d,%d stage=%02X cp=%02X x=%04X %s", cells[cell][1], cells[cell][2],
        r(0x1F7A), r(0x1F81), r(0x0BAD) | (r(0x0BAE) << 8), block()))
      phase = "next"
    end
  end
end, emu.eventType.endFrame)
