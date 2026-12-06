-- Print-only experiment: after new-game init, set $1F9B nonzero and see where the game goes.
-- Then press Right + Start at stage select and trace writes to the stage byte and game state.
local frame, armed, poked, last = 0, false, nil, ""
local W = emu.memType.snesWorkRam
local function st()
  return string.format("D1=%02X D2=%02X D3=%02X D4=%02X stage=%02X 1F9B=%02X ss=%02X cur=%02X,%02X",
    emu.read(0xD1,W), emu.read(0xD2,W), emu.read(0xD3,W), emu.read(0xD4,W), emu.read(0x1F7A,W), emu.read(0x1F9B,W),
    emu.read(0x1E49,W), emu.read(0x1E4C,W), emu.read(0x1E4F,W))
end
emu.addMemoryCallback(function(a, v)
  if (a & 0xFFFF) == 0x1F80 and v == 2 then armed = true end
  if poked then
    local s = emu.getState()
    print(string.format("f%05d write %04X<=%02X pc=%02X:%04X", frame, a, v, s["cpu.k"], s["cpu.pc"]))
  end
end, emu.callbackType.write, 0x1F7A, 0x1F81, emu.cpuType.snes, W)
emu.addEventCallback(function()
  local inp = {}
  if not poked and frame > 200 and frame % 90 < 8 then inp.start = true end
  if poked then
    local t = frame - poked
    if t % 120 > 100 and t % 120 < 108 and t < 1500 then inp.right = true end
    if t > 1500 and t % 60 < 6 then inp.b = true end
  end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if armed and not poked then emu.write(0x1F9B, 0x04, W); poked = frame; print("poked 1F9B=04 at f"..frame) end
  local s = st()
  if false then local c=emu.getState(); print(string.format("f%05d pc=%02X:%04X", frame, c["cpu.k"], c["cpu.pc"])) end
  if s ~= last then print(string.format("f%05d %s", frame, s)); last = s end
  if frame > 4500 then emu.stop(0) end
end, emu.eventType.endFrame)
