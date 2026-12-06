-- Print-only: logs every CPU write to watched WRAM addresses with PC and the top of the stack.
local watch = { [0x7E1F7A] = "stage" }
local frame = 0
local function stack()
  local s = emu.getState()
  local sp = s["cpu.sp"]; local t = {}
  for i = 1, 9 do t[#t+1] = string.format("%02X", emu.read(sp + i, emu.memType.snesMemory)) end
  return table.concat(t, " ")
end
for addr, name in pairs(watch) do
  emu.addMemoryCallback(function(a, v)
    local s = emu.getState()
    print(string.format("f%05d %s<=%02X pc=%02X:%04X stack=%s", frame, name, v, s["cpu.k"], s["cpu.pc"], stack()))
  end, emu.callbackType.write, addr, addr, emu.cpuType.snes)
end
emu.addEventCallback(function()
  if frame > 200 and frame < 1000 and frame % 90 < 8 then emu.setInput({start = true}, 0) end
end, emu.eventType.inputPolled)
emu.addEventCallback(function() frame = frame + 1; if frame >= 1200 then emu.stop(0) end end, emu.eventType.endFrame)
