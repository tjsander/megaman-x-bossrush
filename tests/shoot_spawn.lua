-- Print-only: pick cell CELL_X,CELL_Y holding the given buttons, wait for gameplay, then print X's position
-- and a hex-encoded PNG screenshot (no file access needed). Filled in by tests/shoot_spawns.py.
local W = emu.memType.snesWorkRam
local frame, phase, t0 = 0, "boot", 0
local function r(a) return emu.read(a, W) end
local hold = HOLD_BUTTONS
WALK = WALK_MODE
SHOTS, LASTSHOT = {}, 0
for _, t in ipairs({SHOT_LIST}) do SHOTS[t] = true; LASTSHOT = math.max(LASTSHOT, t) end
emu.addEventCallback(function()
  local inp = {}
  if phase == "boot" and frame % 90 < 8 and frame > 200 then inp.start = true end
  if phase == "pick" and frame - t0 >= 10 and frame - t0 < 30 then
    for k, v in pairs(hold) do inp[k] = v end
    if frame - t0 >= 20 then inp[CONFIRM] = true end
  end
  if phase == "play" and WALK then
    local t = frame - t0
    inp.right = (t % 400) < 340              -- walk right, pausing so doors/scenes can play
    if (t % 400) >= 340 and (t % 400) < 350 then inp.b = true end
    if (t % 120) < 10 then inp.a = false end
  end
  emu.setInput(inp, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  frame = frame + 1
  if phase == "boot" and r(0xD1) == 2 and r(0xD2) == 0 and r(0x1E49) == 4 then
    emu.write(0x1E4C, CELL_X, W); emu.write(0x1E4F, CELL_Y, W); phase = "pick"; t0 = frame
  elseif phase == "pick" and r(0xD2) == 4 and r(0xD3) == 4 then phase = "play"; t0 = frame
  elseif phase == "play" and WALK and SHOTS[frame - t0] then
    print(string.format("POS t=%d stage=%02X cp=%02X x=%04X y=%04X hp=%02X", frame - t0, r(0x1F7A), r(0x1F81),
      r(0x0BAD) | (r(0x0BAE) << 8), r(0x0BB0) | (r(0x0BB1) << 8), r(0x0BCF)))
    local png = emu.takeScreenshot()
    local hex = {}
    for i = 1, #png do hex[#hex + 1] = string.format("%02x", png:byte(i)) end
    print("PNG " .. table.concat(hex))
    if frame - t0 >= LASTSHOT then emu.stop(0) end
  elseif phase == "play" and not WALK and frame - t0 == WAIT then
    print(string.format("POS stage=%02X cp=%02X x=%04X y=%04X sub=%02X", r(0x1F7A), r(0x1F81),
      r(0x0BAD) | (r(0x0BAE) << 8), r(0x0BB0) | (r(0x0BB1) << 8), r(0x1F7B)))
    local png = emu.takeScreenshot()
    local hex = {}
    for i = 1, #png do hex[#hex + 1] = string.format("%02x", png:byte(i)) end
    print("PNG " .. table.concat(hex))
    emu.stop(0)
  end
  if frame > 9000 then print("TIMEOUT"); emu.stop(1) end
end, emu.eventType.endFrame)
