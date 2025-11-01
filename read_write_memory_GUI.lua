-- Minimal live bind untuk MemoryRecord "score"
local DESCRIPTION = "score"
local INTERVAL_MS = 50 -- refresh tiap 50ms

local function safe(f, ...) local ok,res=pcall(f,...) if ok then return res end return nil end

-- cari MemoryRecord berdasarkan Description
local function findMR(desc)
    local al = getAddressList()
    local mr = safe(function() return al.getMemoryRecordByDescription(desc) end)
    if mr then return mr end
    for i=0,(al.Count or 0)-1 do
        local r = safe(function() return al.getMemoryRecord(i) end)
        if r and safe(function() return r.Description end) == desc then return r end
    end
    return nil
end

local mr = findMR(DESCRIPTION)
if not mr then
    showMessage("MemoryRecord '"..DESCRIPTION.."' tidak ditemukan")
    return
end

local addr = safe(function() return mr.getAddress and mr:getAddress() end) or safe(function() return mr.Address end)
if not addr then
    showMessage("Gagal resolve address")
    return
end

local vt = tostring(safe(function() return mr.VarType end) or "4 Bytes"):lower()

-- fungsi baca memory
local function readVal()
    if vt:find("float") then return safe(function() return readFloat(addr) end)
    elseif vt:find("double") then return safe(function() return readDouble(addr) end)
    elseif vt:find("byte") then
        local b = safe(function() return readBytes(addr,1) end)
        if b and #b>0 then return string.byte(b,1) end
        return nil
    else
        return safe(function() return readInteger(addr) end)
    end
end

-- fungsi tulis memory
local function writeVal(v)
    local n = tonumber(v)
    if not n then return end
    if vt:find("float") then safe(function() writeFloat(addr,n) end)
    elseif vt:find("double") then safe(function() writeDouble(addr,n) end)
    elseif vt:find("byte") then safe(function() writeBytes(addr,string.char(math.floor(n%256))) end)
    else safe(function() writeInteger(addr,math.floor(n)) end)
    end
end

-- buat form sederhana
local f = createForm(false)
f.Caption = "Score Live Bind"
f.Width = 360; f.Height = 100; f.Position = "poScreenCenter"

local lbl = createLabel(f)
lbl.Caption = "Desc: "..DESCRIPTION.."  Type: "..vt
lbl.Left = 8; lbl.Top = 8; lbl.Width = 340

local edt = createEdit(f)
edt.Left = 8; edt.Top = 32; edt.Width = 340
edt.Text = tostring(readVal() or 0)

-- ketika user mengetik → tulis langsung ke memory
edt.OnChange = function(s)
    writeVal(s.Text)
end

-- timer live update → baca memory tiap interval
local t = createTimer(f)
t.Interval = INTERVAL_MS
t.OnTimer = function()
    local val = readVal()
    if val and edt.Text ~= tostring(val) then
        local selStart, selLen = nil, nil
        pcall(function() selStart=edt.SelStart; selLen=edt.SelLength end)
        edt.Text = tostring(val)
        pcall(function()
            if selStart and selLen then
                edt.SelStart = math.min(selStart, #edt.Text)
                edt.SelLength = math.min(selLen, #edt.Text - edt.SelStart)
            end
        end)
    end
end
t.Enabled = true

f.show()
