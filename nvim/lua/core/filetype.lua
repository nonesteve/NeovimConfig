vim.filetype.add({
  pattern = {
    -- 匹配完整的文件名
    -- 匹配包含目录的文件名（防止路径干扰）
    [".*/CMakeLists%.txt"] = "cmake",
    ["CMakeLists%.txt"] = "cmake",
  },
})