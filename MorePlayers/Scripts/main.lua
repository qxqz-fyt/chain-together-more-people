--[[
  MorePlayers —— 《链在一起 / Chained Together》多人联机人数上限 Mod
  =====================================================================
  作用：突破游戏默认 4 人上限，让主机可以开更多人（默认 8 人）。

  原理（已在运行时通过 UE4SS 反射确认）：
    * 游戏实例 CustomGI_C 上有属性 MaxPlayers（默认 = 4），这就是人数上限。
    * 建房间界面（W_CreateSession）里的玩家数下拉框是
      W_ComboBox_NumPlayerSelect，它的选项只有 1~4。
    * 引擎的 GameSession 上也有 MaxPlayers，同样需要同步（只调大、不调小）。

  本 Mod 做：
    1. 把 CustomGI_C.MaxPlayers 设成目标值。
    2. 把 GameSession.MaxPlayers（若存在且小于目标值）设成目标值。
    3. 尽量给玩家数下拉框补上 5~MaxPlayers 的选项。
    4. 周期性地重新应用，避免游戏在切场景 / 建房时把值重置。

  使用前先改下面的 CONFIG。
  依赖：UE4SS v4.0.0 已注入本游戏（本仓库不包含 UE4SS 本体）。
--]]

local MOD_NAME = "MorePlayers"
local VERSION = "0.1.0"

-- ============ 配置区 ============
local CONFIG = {
    MaxPlayers = 8,          -- 想要的人数上限（推荐 5~16）
    PollIntervalMs = 2000,   -- 重新应用间隔（毫秒）
    ExtendUiOptions = true,  -- 是否尝试给下拉框补 5~MaxPlayers 的选项
}
-- ================================

local function log(fmt, ...)
    local ok, msg = pcall(string.format, fmt, ...)
    if ok then
        print(string.format("[%s] %s", MOD_NAME, msg))
    else
        print(string.format("[%s] %s", MOD_NAME, tostring(fmt)))
    end
end

local function safeCall(fn, fallback)
    local ok, res = pcall(fn)
    if ok then return res end
    return fallback
end

-- 安全读取对象属性；只有是数值时才返回，否则返回 nil
local function getNum(obj, name)
    return safeCall(function()
        local v = obj[name]
        if type(v) == "number" then return v end
        return nil
    end, nil)
end

-- 安全写入对象属性；返回是否成功
local function setNum(obj, name, value)
    return safeCall(function() obj[name] = value return true end, false)
end

-- 1) 设置游戏实例 CustomGI_C.MaxPlayers
local function applyGameInstanceMaxPlayers()
    local gi = safeCall(function() return FindFirstOf("CustomGI_C") end, nil)
    if not gi then
        return
    end
    local cur = getNum(gi, "MaxPlayers")
    if cur == nil or cur == CONFIG.MaxPlayers then
        return
    end
    if setNum(gi, "MaxPlayers", CONFIG.MaxPlayers) then
        log("CustomGI_C.MaxPlayers: %d -> %d", cur, CONFIG.MaxPlayers)
    end
end

-- 2) 设置引擎 GameSession.MaxPlayers（只调大，不调小）
local function applyGameSessionMaxPlayers()
    local gs = safeCall(function() return FindFirstOf("GameSession") end, nil)
    if not gs then
        return
    end
    local cur = getNum(gs, "MaxPlayers")
    if cur ~= nil and cur < CONFIG.MaxPlayers then
        if setNum(gs, "MaxPlayers", CONFIG.MaxPlayers) then
            log("GameSession.MaxPlayers: %d -> %d", cur, CONFIG.MaxPlayers)
        end
    end
end

-- 3) 给玩家数下拉框补选项（尽力而为；只做一次）
local comboExtended = false
local function extendPlayerCountCombo()
    if comboExtended or not CONFIG.ExtendUiOptions then
        return
    end
    local combos = safeCall(function() return FindAllOf("W_ComboBox_C") end, nil)
    if not combos then
        return
    end
    for _, combo in ipairs(combos) do
        local full = safeCall(function() return combo:GetFullName() end, "")
        if full and tostring(full):find("NumPlayerSelect", 1, true) then
            local added = 0
            for i = 5, CONFIG.MaxPlayers do
                local opt = tostring(i) .. " Players"
                local ok = safeCall(function() combo:AddOneOption(opt) return true end, false)
                if ok then
                    added = added + 1
                end
            end
            if added > 0 then
                log("已给人数下拉框补充 %d 个选项（5~%d）", added, CONFIG.MaxPlayers)
            else
                log("未能补充下拉框选项（该版本 ComboBox 接口可能不同；上限本身仍生效）")
            end
            comboExtended = true
            break
        end
    end
end

local function applyOnce()
    applyGameInstanceMaxPlayers()
    applyGameSessionMaxPlayers()
    extendPlayerCountCombo()
end

-- 周期性地重新应用，防止被游戏重置
local function startLoop()
    local function tick()
        applyOnce()
        safeCall(function() ExecuteWithDelay(CONFIG.PollIntervalMs, tick) end)
    end
    safeCall(function() ExecuteWithDelay(CONFIG.PollIntervalMs, tick) end)
end

log("已加载 v" .. VERSION .. "（目标人数上限 = %d）", CONFIG.MaxPlayers)

applyOnce()
startLoop()
