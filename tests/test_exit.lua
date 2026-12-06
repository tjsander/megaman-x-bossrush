-- Print-only: pick cell CELL_X,CELL_Y, open the pause menu, press Right, step the cursor down until it is on Exit (index 9),
-- press Start, and report whether the game returns to stage select.
local W = emu.memType.snesWorkRam
local frame, phase, t0, cursor = 0, "boot", 0, -1
local function r(a) return emu.read(a, W) end
emu.addMemoryCallback(function()
  local s = emu.getState()
  cursor = emu.read((s["cpu.d"] + 0x0A) & 0xFFFF, W)
end, emu.callbackType.exec, 0x80C6F9, 0x80C6F9, emu.cpuType.snes)
emu.addEventCallback(function()
  local inp, t = {}, frame - t0
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if phase == "pick" and t >= 10 and t < 16 then inp.b = true end
  if phase == "play" and t >= 60 and t < 66 then inp.start = true end          -- open pause menu
  if phase == "menu" and t >= 10 and t < 14 then inp.right = true end           -- right column (5-9)
  if phase == "menu" and t >= 30 and cursor ~= 9 and t % 20 < 4 then inp.down = true end   -- step down to Exit
  if phase == "menu" and cursor == 9 and t % 20 >= 10 and t % 20 < 14 then inp.start = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  local t = frame - t0
  if phase == "boot" and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then
    emu.write(0x1E4C, CELL_X, W); emu.write(0x1E4F, CELL_Y, W); phase = "pick"; t0 = frame
  elseif phase == "pick" and r(0xD2) == 4 and r(0xD3) == 4 then phase = "play"; t0 = frame; stage = r(0x1F7A)
  elseif phase == "play" and t > 100 then phase = "menu"; t0 = frame
  elseif phase == "menu" and r(0xD2) ~= 4 then phase = "out"; t0 = frame
  elseif phase == "menu" and t > 1500 then print(string.format("EXIT stage=%02X stuck cursor=%d", stage, cursor)); emu.stop(1)
  elseif phase == "out" then
    if r(0xD2) == 0 and r(0x1E49) == 4 then print(string.format("EXIT stage=%02X select", stage)); emu.stop(0) end
    if t > 1500 then print(string.format("EXIT stage=%02X lost D2=%02X D3=%02X", stage, r(0xD2), r(0xD3))); emu.stop(1) end
  end
  if frame > 15000 then print("EXIT timeout " .. phase); emu.stop(1) end
end, emu.eventType.endFrame)
