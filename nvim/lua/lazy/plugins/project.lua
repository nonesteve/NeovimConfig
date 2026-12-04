return   {
    {
    "ahmedkhalf/project.nvim",
    commit = "8c6bad7d22eef1b71144b401c9f74ed01526a4fb",
    event = "VeryLazy",
    opts = {
      manual_mode = true, -- 建议设为 false，让它自动识别项目根目录（.git等）
      show_hidden = false,
      datapath = vim.fn.stdpath("data"),

    },
    
    config = function(_, opts)
      require("project_nvim").setup(opts)
    end,
},

    {
        "folke/persistence.nvim",
        version = "v3.1.0",
        event = "BufReadPre", -- 只有打开文件时才激活，不影响启动速度
        opts = {
            need = 1,
        },
            keys = {
    },
    },
}
