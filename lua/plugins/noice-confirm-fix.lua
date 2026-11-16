-- Confirm prompts (Rollback, Checkout, …) opened from a right-click menu showed only their
-- buttons, without the question. With Neovim >= 0.11 a confirm() reaches noice in two steps
-- (the question, then the command line with the buttons) that noice joins into one dialog.
-- When the prompt is opened by a mouse click, the release of that click makes Neovim hide the
-- prompt and show it again straight away; noice dropped the question on the hide, so the
-- re-shown prompt had only the buttons. Keep the dialog when the same prompt comes right back.

local function patch()
  local ok, cmdline = pcall(require, "noice.ui.cmdline")
  if not ok or cmdline._ide_confirm_fix or type(cmdline.on_show) ~= "function" or type(cmdline.on_hide) ~= "function" then
    return
  end
  cmdline._ide_confirm_fix = true
  local on_show, on_hide = cmdline.on_show, cmdline.on_hide
  local showing -- prompt of the confirm dialog on screen
  local pending -- dialog hidden a moment ago: { prompt, remove }

  cmdline.on_show = function(event, content, pos, firstc, prompt, ...)
    if pending and prompt == pending.prompt then
      -- the same prompt again: keep the dialog that is already there
      cmdline._on_hide, showing, pending = pending.remove, pending.prompt, nil
      return
    end
    local joining = cmdline.confirm_message ~= nil
    local res = on_show(event, content, pos, firstc, prompt, ...)
    if joining and cmdline.confirm_message == nil then
      showing = prompt
    end
    return res
  end

  cmdline.on_hide = function(...)
    if showing and cmdline._on_hide then
      -- don't remove the dialog yet: it's only a redraw if the prompt comes right back
      local p = { prompt = showing, remove = cmdline._on_hide }
      pending, showing, cmdline._on_hide = p, nil, nil
      vim.defer_fn(function()
        if pending == p then
          pending = nil
          p.remove()
        end
      end, 100)
    end
    showing = nil
    return on_hide(...)
  end
end

return {
  {
    "folke/noice.nvim",
    optional = true,
    opts = function()
      patch()
    end,
  },
}
