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
DEBUG = false
lastsig = ""
sawFortress = false
enteredStage = 0
-- The weapon-get ($80:AB9A) and password ($80:EFBE) screens must never run after a stage.
for _, a in ipairs({0x80AB9A, 0x80EFBE}) do
  emu.addMemoryCallback(function()
    print(string.format("FAIL post-stage screen at %06X ran", a))
  end, emu.callbackType.exec, a, a, emu.cpuType.snes)
end
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if press == "b" then inp[CONFIRM_BTN] = true end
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
      -- simulate the boss kill: set the stage's weapon bit (as $84:AA10 does) and run the stage-exit flow
      if r(0x1F7A) <= 8 then
        local slot = 0x1F88 + 2 * (r(0x1F7A) - 1)
        emu.write(slot, r(slot) | 0x40, W)
      end
      enteredStage = r(0x1F7A)
      emu.write(0x1F23, 0x80, W)  -- boss defeated + weapon-get finished (stage handler then exits via $D3=08 -> 0A)
      phase = "exit"; t0 = frame
    end
  elseif phase == "exit" then
    local t = frame - t0
    local sig = string.format("D2=%02X D3=%02X D4=%02X D7=%02X st=%02X ss=%02X", r(0xD2), r(0xD3), r(0xD4), r(0xD7), r(0x1F7A), r(0x1E49))
    if DEBUG and sig ~= lastsig then print(string.format("  t=%d %s", t, sig)); lastsig = sig end
    if r(0x1F7A) >= 9 and r(0x1F7A) <= 0x0C and r(0x1F7A) ~= enteredStage and r(0xD2) == 2 then sawFortress = true end
    if r(0xD2) == 0 and r(0x1E49) == 4 and t > 30 then
      print(string.format("POST %d,%d %s stage=%02X frames=%d", cells[cell][1], cells[cell][2],
        sawFortress and "fortress-cinematic" or "select", r(0x1F7A), t)); phase = "next"
    elseif r(0x1F7A) >= 9 and r(0x1F7A) <= 0x0C and r(0xD2) == 2 then
      print(string.format("POST %d,%d fortress stage=%02X D2=%02X", cells[cell][1], cells[cell][2], r(0x1F7A), r(0xD2))); phase = "next"
    elseif t > 2000 then
      print(string.format("POST %d,%d timeout D2=%02X D3=%02X stage=%02X ss=%02X", cells[cell][1], cells[cell][2], r(0xD2), r(0xD3), r(0x1F7A), r(0x1E49))); phase = "next"
    end
  end
end, emu.eventType.endFrame)
