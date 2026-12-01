local awful = require("awful")
local gears = require("gears")

local carousel = { name = "carousel" }
-- Re-arrange on focus changes so the strip scrolls to the newly focused column
carousel.need_focus_update = true

local ratios = setmetatable({}, { __mode = "k" })
local scroll_by_tag = setmetatable({}, { __mode = "k" })
local anim_timers = setmetatable({}, { __mode = "k" })
local anim_state = setmetatable({}, { __mode = "k" }) -- tag -> { target, n, total }
local presets = { 0.85, 1.0, 0.5 }
local ANIM_DURATION = 0.20
local ANIM_STEP = 0.016

local function ease_out_cubic(t)
    local inv = 1 - t
    return 1 - inv * inv * inv
end

local function stop_anim(t)
    if not t or not anim_timers[t] then return end
    anim_timers[t]:stop()
    anim_timers[t] = nil
    anim_state[t] = nil
end

local function has_fullscreen(t)
    if not t or not t.valid then return false end
    for _, c in ipairs(t:clients()) do
        if c.valid and c.fullscreen and not c.minimized then return true end
    end
    return false
end

function carousel.get_ratio(c)
    return ratios[c] or presets[1]
end

local function ensure_tiled(c)
    if c.maximized then c.maximized = false end
    if c.fullscreen then c.fullscreen = false end
    if c.floating then c.floating = false end
end

function carousel.set_ratio(c, r)
    if not c then return end
    ensure_tiled(c)
    ratios[c] = r
    awful.layout.arrange(c.screen)
end

function carousel.cycle_width(c)
    c = c or client.focus
    if not c then return end
    if c.floating or c.maximized then
        carousel.set_ratio(c, presets[1])
        return
    end
    local cur = carousel.get_ratio(c)
    for i, v in ipairs(presets) do
        if math.abs(cur - v) < 0.05 then
            carousel.set_ratio(c, presets[(i % #presets) + 1])
            return
        end
    end
    carousel.set_ratio(c, presets[1])
end

function carousel.step_width(c, delta)
    c = c or client.focus
    if not c then return end
    ensure_tiled(c)
    carousel.set_ratio(c, math.max(0.30, math.min(1.0, carousel.get_ratio(c) + delta)))
end

function carousel.focus(delta)
    local cls = awful.client.tiled(awful.screen.focused())
    if #cls == 0 then
        awful.client.focus.byidx(delta)
        if client.focus then client.focus:raise() end
        return
    end
    local fc = client.focus
    local idx
    for i, c in ipairs(cls) do
        if c == fc then idx = i; break end
    end
    local target = idx and cls[((idx - 1 + delta) % #cls) + 1] or (delta > 0 and cls[1] or cls[#cls])
    if target then
        target:emit_signal("request::activate", "carousel.focus", { raise = true })
    end
end

function carousel.swap(delta)
    local c = client.focus
    if not c or c.floating or c.fullscreen then return end
    awful.client.swap.byidx(delta, c)
    awful.layout.arrange(c.screen)
end

local function write_geometries(p, cls, positions, widths, wa, offset_x)
    for i, c in ipairs(cls) do
        p.geometries[c] = {
            x = wa.x + positions[i] + offset_x,
            y = wa.y,
            width = widths[i],
            height = wa.height,
        }
    end
end

local function apply_strip_step(cls, positions, widths, wa, ug, scroll_x)
    for i, c in ipairs(cls) do
        if c.valid and not c.floating and not c.maximized and not c.fullscreen then
            local bw = c.border_width or 0
            c:geometry({
                x = wa.x + positions[i] - scroll_x + ug,
                y = wa.y + ug,
                width = math.max(1, widths[i] - 2 * bw - 2 * ug),
                height = math.max(1, wa.height - 2 * bw - 2 * ug),
            })
        end
    end
end

local function compute_target_scroll(cls, positions, widths, wa, prev_scroll)
    local target = prev_scroll or 0
    local fc = client.focus
    local fc_idx
    for i, c in ipairs(cls) do
        if c == fc then fc_idx = i; break end
    end
    if fc_idx then
        local left, right = positions[fc_idx], positions[fc_idx] + widths[fc_idx]
        if left < target then target = left end
        if right > target + wa.width then target = right - wa.width end
    end
    local total_w = positions[#cls] + widths[#cls]
    return math.max(0, math.min(target, math.max(0, total_w - wa.width)))
end

function carousel.arrange(p)
    local cls = p.clients
    local s = screen[p.screen]
    local t = p.tag or (s and s.selected_tag) or (cls[1] and cls[1].first_tag)
    if #cls == 0 then stop_anim(t); return end

    -- Keep strip positions and animation intact while a fullscreen client is active
    if has_fullscreen(t) then
        stop_anim(t)
        return
    end

    local wa = p.workarea
    local widths, positions, x = {}, {}, 0
    for i, c in ipairs(cls) do
        widths[i] = math.max(200, math.floor(wa.width * carousel.get_ratio(c)))
        positions[i] = x
        x = x + widths[i]
    end

    if x <= wa.width then
        stop_anim(t)
        if t then scroll_by_tag[t] = 0 end
        write_geometries(p, cls, positions, widths, wa, math.floor((wa.width - x) / 2))
        return
    end

    local prev_scroll = t and scroll_by_tag[t] or nil
    local target = compute_target_scroll(cls, positions, widths, wa, prev_scroll)

    if not t or not t.selected or prev_scroll == nil or math.abs(target - prev_scroll) < 2 then
        stop_anim(t)
        if t then scroll_by_tag[t] = target end
        write_geometries(p, cls, positions, widths, wa, -target)
        return
    end

    local st = anim_state[t]
    if anim_timers[t] and st and st.target == target and st.n == #cls and st.total == x then
        -- arrange caused by the running animation itself: keep it going
        write_geometries(p, cls, positions, widths, wa, -prev_scroll)
        return
    end

    write_geometries(p, cls, positions, widths, wa, -prev_scroll)
    stop_anim(t)

    local ug = p.useless_gap or 0
    local start_x, elapsed = prev_scroll, 0
    local snap_cls = { table.unpack(cls) }

    anim_state[t] = { target = target, n = #cls, total = x }
    anim_timers[t] = gears.timer {
        timeout = ANIM_STEP,
        autostart = true,
        callback = function()
            if not t.valid or not t.selected or has_fullscreen(t) then
                stop_anim(t)
                return false
            end
            elapsed = elapsed + ANIM_STEP
            local prog = math.min(1.0, elapsed / ANIM_DURATION)
            local cur = math.floor(start_x + (target - start_x) * ease_out_cubic(prog) + 0.5)
            scroll_by_tag[t] = cur
            apply_strip_step(snap_cls, positions, widths, wa, ug, cur)
            if prog < 1.0 then return true end
            scroll_by_tag[t] = target
            anim_timers[t] = nil
            anim_state[t] = nil
            return false
        end,
    }
end

return carousel
