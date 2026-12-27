-- Colors the lines around the active window.
--
-- Each window only owns the lines on its right and bottom, so there's no highlight
-- group for all four sides. Instead, colored lines are drawn on top of the regular
-- ones, using tiny popups that can't be focused.
--
-- The lines between stacked windows only exist with a global statusline (laststatus=3).

local M = {}

-- corners that fit each combination of horizontal and vertical lines, in this order:
-- top left, top right, bottom left, bottom right
local corners = {
    ['─│'] = { '┌', '┐', '└', '┘' },
    ['━┃'] = { '┏', '┓', '┗', '┛' },
    ['═║'] = { '╔', '╗', '╚', '╝' },
    ['━│'] = { '┍', '┑', '┕', '┙' },
    ['─┃'] = { '┎', '┒', '┖', '┚' },
    ['═│'] = { '╒', '╕', '╘', '╛' },
    ['─║'] = { '╓', '╖', '╙', '╜' },
}

local line_wins = {}
local last_layout = nil

local function draw_line(row, col, lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

    local win = vim.api.nvim_open_win(buf, false, {
        relative = 'editor',
        row = row,
        col = col,
        height = #lines,
        width = vim.fn.strdisplaywidth(lines[1]),
        style = 'minimal',
        border = 'none',
        focusable = false,
        zindex = 1,
        noautocmd = true,
    })
    vim.wo[win].winhighlight = 'NormalFloat:ActiveWinSeparator'
    table.insert(line_wins, win)
end

local function has_neighbor(direction)
    return vim.fn.winnr(direction) ~= vim.fn.winnr()
end

-- same characters as the regular lines, which are set by the 'fillchars' option
local function get_chars()
    local fillchars = vim.opt_global.fillchars:get()
    local horizontal, vertical = fillchars.horiz or '─', fillchars.vert or '│'
    -- for any other characters, just extend the horizontal line
    local fallback = { horizontal, horizontal, horizontal, horizontal }
    return horizontal, vertical, corners[horizontal .. vertical] or fallback
end

local function draw()
    local win = vim.api.nvim_get_current_win()
    local is_popup = vim.api.nvim_win_get_config(win).relative ~= ''
    if is_popup then return end

    local row, col = unpack(vim.api.nvim_win_get_position(win))
    local height, width = vim.api.nvim_win_get_height(win), vim.api.nvim_win_get_width(win)
    local left, right = has_neighbor('h'), has_neighbor('l')
    local up, down = has_neighbor('k'), has_neighbor('j')
    local horizontal, vertical, corner = get_chars()

    -- drawing triggers the autocommands below again, so stop if nothing changed
    local layout = {
        vim.api.nvim_get_current_tabpage(), row, col, height, width,
        left, right, up, down, horizontal, vertical,
    }
    if vim.deep_equal(layout, last_layout) and vim.iter(line_wins):all(vim.api.nvim_win_is_valid) then return end
    last_layout = layout

    for _, line_win in ipairs(line_wins) do pcall(vim.api.nvim_win_close, line_win, true) end
    line_wins = {}

    local function draw_vertical(line_col, top_corner, bottom_corner)
        local lines = {}
        if up then table.insert(lines, top_corner) end
        for _ = 1, height do table.insert(lines, vertical) end
        if down then table.insert(lines, bottom_corner) end
        draw_line(up and row - 1 or row, line_col, lines)
    end

    if left then draw_vertical(col - 1, corner[1], corner[3]) end
    if right then draw_vertical(col + width, corner[2], corner[4]) end
    if up then draw_line(row - 1, col, { horizontal:rep(width) }) end
    if down then draw_line(row + height, col, { horizontal:rep(width) }) end
end

---@param opts { color: string, background: string }
function M.setup(opts)
    vim.api.nvim_set_hl(0, 'ActiveWinSeparator', { fg = opts.color, bg = opts.background })

    local group = vim.api.nvim_create_augroup('active_border', { clear = true })
    vim.api.nvim_create_autocmd({ 'WinEnter', 'WinResized', 'TabEnter', 'VimResized' }, {
        group = group,
        callback = function() vim.schedule(draw) end,
    })
    vim.api.nvim_create_autocmd('OptionSet', {
        group = group,
        pattern = 'fillchars',
        callback = function() vim.schedule(draw) end,
    })
end

return M
