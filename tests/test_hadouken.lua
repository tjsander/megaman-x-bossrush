-- Print-only: pick stage 01, wait until X stands, perform down, down-forward, forward + Y at full HP,
-- and report whether X enters the Hadouken state ($0BAA = $42, set at $81:A0E1).
local W = emu.memType.snesWorkRam
local frame, phase, t0, got = 0, "boot", 0, false
local function r(a) return emu.read(a, W) end
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if phase == "pick" and frame - t0 >= 20 and frame - t0 < 30 then inp.b = true end
  if phase == "play" and frame - t0 >= 150 then
    local t = frame - t0 - 150
    if t < 4 then inp.down = true
    elseif t < 8 then inp.down = true; inp.right = true
    elseif t < 14 then inp.right = true; if t >= 10 then inp.y = true end end
  end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if phase == "boot" and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then
    emu.write(0x1E4C, 1, W); emu.write(0x1E4F, 0, W); phase = "pick"; t0 = frame
  elseif phase == "pick" and r(0xD2) == 4 and r(0xD3) == 4 then phase = "play"; t0 = frame
  elseif phase == "play" then
    if r(0x0BAA) == 0x42 then got = true end
    if frame - t0 > 200 then
      print(string.format("HADOUKEN %s 1F7E=%02X", got and "fired" or "no", r(0x1F7E))); emu.stop(0)
    end
  end
end, emu.eventType.endFrame)
