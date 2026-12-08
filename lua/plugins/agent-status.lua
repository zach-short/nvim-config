-- The state of each Claude Code session in the tabline (replaces lua/core/claude_status.lua).
-- The hooks come from the Claude Code plugin of the same repository.
return {
    "zach-short/agent-status.nvim",
    event = "VeryLazy",
    opts = { tabline = true },
    keys = {
        { "<leader>aa", "<cmd>AgentStatus<cr>", desc = "Claude sessions" },
        { "<leader>an", "<cmd>AgentStatusNext<cr>", desc = "Next waiting Claude session" },
    },
}
