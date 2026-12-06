-- Print-only: skip intro (set $1F9B), pick the default stage (01) with B,
-- force checkpoint $1F81=2 when the stage-start reset writes it, then look for X's position in WRAM.
local frame, armed, poked, cp, forced = 0, false, nil, nil, false
local W = emu.memType.snesWorkRam
emu.addMemoryCallback(function(a, v)
  a = a & 0xFFFF
  if a == 0x1F80 and v == 2 then armed = true end
  if a == 0x1F81 and poked and not cp then local s = emu.getState(); if s["cpu.pc"] == 0x9960 then cp = frame end end
end, emu.callbackType.write, 0x1F80, 0x1F81, emu.cpuType.snes, W)
emu.addEventCallback(function()
  local inp = {}
  if not poked and frame > 200 and frame % 90 < 8 then inp.start = true end
  if poked and frame - poked > 200 and frame - poked < 400 and frame % 60 < 6 then inp.b = true end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if armed and not poked then emu.write(0x1F9B, 0x04, W); poked = frame end
  if cp and not forced then forced = true; emu.write(0x1F81, 0x02, W); print("forced checkpoint 2 at f"..frame) end
  if cp and (frame == cp + 400 or frame == cp + 600) then
    local hits = {}
    for a = 0x0000, 0x1FFE do
      local v = emu.read(a, W) | (emu.read(a + 1, W) << 8)
      if v >= 0x1C40 and v <= 0x1CC0 then hits[#hits+1] = string.format("%04X=%04X", a, v) end
    end
    print(string.format("f%05d stage=%02X cp=%02X D2=%02X D3=%02X words near 1C80: %s", frame,
      emu.read(0x1F7A,W), emu.read(0x1F81,W), emu.read(0xD2,W), emu.read(0xD3,W), table.concat(hits, " ")))
  end
  if cp and frame > cp + 610 then emu.stop(0) end
  if frame > 6000 then print("timeout"); emu.stop(0) end
end, emu.eventType.endFrame)
