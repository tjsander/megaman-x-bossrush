-- Print-only probe: presses Start periodically to get into the game,
-- and prints the progress block $7E:1F70-$1F9F whenever it changes.
local frame, last = 0, ""
local function block()
  local t = {}
  for a = 0x1F70, 0x1F9F do t[#t+1] = string.format("%02X", emu.read(a, emu.memType.snesWorkRam)) end
  return table.concat(t, " ")
end
emu.addEventCallback(function()
  if frame < 5000 and frame % 90 < 8 and frame > 200 then emu.setInput({start = true}, 0) end
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  local b = block()
  if b ~= last then print(string.format("f%05d %s", frame, b)); last = b end
  if frame >= 7000 then emu.stop(0) end
end, emu.eventType.endFrame)
