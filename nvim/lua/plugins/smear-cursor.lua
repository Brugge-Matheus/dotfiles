-- Cursor "deslizante": ao mover o cursor ele deixa um rastro suave (smear) ate a nova
-- posicao, estilo Neovide. Funciona em qualquer terminal (ghostty/tmux incluso).
-- Desliga/liga na hora com :SmearCursorToggle  (ou <leader>uS).
return {
  {
    "sphamba/smear-cursor.nvim",
    event = "VeryLazy",
    opts = {
      smear_between_buffers = true,   -- anima ao trocar de janela/buffer
      smear_between_neighbor_lines = true, -- anima tambem j/k (linha a linha)
      scroll_buffer_space = true,     -- anima durante scroll
      legacy_computing_symbols_support = true, -- bordas mais finas (fonte Nerd/Symbols)
      -- Velocidade/rastro (menor = mais lento e mais comprido):
      stiffness = 0.8,
      trailing_stiffness = 0.5,
      distance_stop_animating = 0.5,
      -- Nao anima no modo insert (digitar nao fica "voando"):
      smear_insert_mode = false,
    },
    keys = {
      { "<leader>uS", "<cmd>SmearCursorToggle<cr>", desc = "Toggle cursor animado" },
    },
  },
}
