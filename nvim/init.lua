if vim.loader then
  vim.loader.enable()
end

require("core.filetype");
require("core.options");
require("lazy.lazy-init");
require("util.buffer");
require("core.keymaps");

