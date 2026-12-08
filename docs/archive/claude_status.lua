-- Colors nvim tabs by the status of a Claude Code session running in a
-- terminal buffer inside that tab. Fed by ~/.claude/hooks/nvim-claude-status.sh,
-- which calls ClaudeStatusUpdate() over RPC via $NVIM.
--
-- Statuses: busy (working) / waiting (needs permission or input) / done (finished)

local M = {}

-- rose-pine palette: gold / love / foam
local status_colors = {
    busy = "#f6c177",
    waiting = "#eb6f92",
    done = "#9ccfd8",
}

local status_icons = {
    busy = "⚡ ",
    waiting = "⏳ ",
    done = "✅ ",
}

local function set_highlights()
    local tab = vim.api.nvim_get_hl(0, { name = "TabLine", link = false })
    local sel = vim.api.nvim_get_hl(0, { name = "TabLineSel", link = false })
    for status, fg in pairs(status_colors) do
        local name = status:sub(1, 1):upper() .. status:sub(2)
        vim.api.nvim_set_hl(0, "ClaudeTab" .. name, { fg = fg, bg = tab.bg, bold = true })
        vim.api.nvim_set_hl(0, "ClaudeTab" .. name .. "Sel", { fg = fg, bg = sel.bg, bold = true })
    end
end

-- Terminal buffer whose job is an ancestor of the calling Claude process
local function find_claude_buf(ancestor_pids)
    local set = {}
    for _, p in ipairs(ancestor_pids) do
        set[p] = true
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "terminal" then
            local job_pid = vim.b[buf].terminal_job_pid
            if job_pid and set[job_pid] then
                return buf
            end
        end
    end
end

-- Called by ~/.claude/hooks/nvim-claude-status.sh
function _G.ClaudeStatusUpdate(status, ancestor_pids)
    local buf = find_claude_buf(ancestor_pids)
    if not buf then
        return 0
    end
    vim.b[buf].claude_status = status ~= "clear" and status or nil
    if status == "clear" then
        vim.b[buf].claude_topic = nil
    end
    vim.schedule(function()
        vim.cmd.redrawtabline()
    end)
    return 1
end

-- Called by ~/.claude/hooks/nvim-claude-topic.sh with a 2-3 word tag
-- describing what the session is currently about.
function _G.ClaudeTopicUpdate(topic, ancestor_pids)
    local buf = find_claude_buf(ancestor_pids)
    if not buf then
        return 0
    end
    vim.b[buf].claude_topic = topic ~= "" and topic or nil
    vim.schedule(function()
        vim.cmd.redrawtabline()
    end)
    return 1
end

-- Highest-priority Claude status among buffers visible in a tab
local priority = { waiting = 3, busy = 2, done = 1 }
local function tab_status(tabpage)
    local best
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage)) do
        local status = vim.b[vim.api.nvim_win_get_buf(win)].claude_status
        if status and (not best or (priority[status] or 0) > priority[best]) then
            best = status
        end
    end
    return best
end

local function tab_label(tabpage)
    local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tabpage))
    if vim.b[buf].claude_topic then
        return vim.b[buf].claude_topic
    end
    local name = vim.fn.bufname(buf)
    if name == "" then
        return "[No Name]"
    end
    -- term://<cwd>//<pid>:<cmd> -> show the command; renamed buffers fall through
    local cmd = name:match("^term://.-//%d+:(.*)")
    if cmd then
        return vim.fn.fnamemodify(cmd, ":t")
    end
    return vim.fn.fnamemodify(name, ":t")
end

function M.render()
    local parts = {}
    local current = vim.api.nvim_get_current_tabpage()
    for i, tabpage in ipairs(vim.api.nvim_list_tabpages()) do
        local is_current = tabpage == current
        local status = tab_status(tabpage)
        local hl, icon = is_current and "TabLineSel" or "TabLine", ""
        if status then
            local name = status:sub(1, 1):upper() .. status:sub(2)
            hl = "ClaudeTab" .. name .. (is_current and "Sel" or "")
            icon = status_icons[status]
        end
        parts[#parts + 1] = string.format("%%%dT%%#%s# %d %s%s ", i, hl, i, icon, tab_label(tabpage))
    end
    return table.concat(parts) .. "%#TabLineFill#%T"
end

function M.setup()
    set_highlights()
    vim.o.tabline = "%!v:lua.require'core.claude_status'.render()"

    vim.api.nvim_create_autocmd("ColorScheme", {
        callback = set_highlights,
        desc = "Re-apply Claude tab status highlights",
    })

    -- Entering the terminal acknowledges a finished session
    vim.api.nvim_create_autocmd("TermEnter", {
        callback = function(ev)
            if vim.b[ev.buf].claude_status == "done" then
                vim.b[ev.buf].claude_status = nil
                vim.cmd.redrawtabline()
            end
        end,
        desc = "Clear Claude 'done' status when terminal is focused",
    })
end

return M
