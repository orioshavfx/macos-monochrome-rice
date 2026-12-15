-- The dashboard greets with the rice's name instead of the LazyVim logo.
return {
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        preset = {
          header = [[
monochrome rice
   n v i m   ]],
        },
      },
    },
  },
}
