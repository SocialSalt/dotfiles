vim.pack.add({
  "https://github.com/neovim/nvim-lspconfig",
}, { confirm = false })



-- stylua: ignore start
local lsps = vim
  .iter(require("config.lsp.languages"))
  :map(function(lang) return lang.lsp end)
  :filter(function(lsp) return lsp end)
  :flatten()
  :totable()
-- stylua: ignore end

vim.lsp.config("vtsls", {
  settings = {
    typescript = {
      tsserver = {
        maxTsServerMemory = 8192,
      },
      suggest = {
        completeFunctionCalls = true,
      },
    },
    javascript = {
      tsserver = {
        maxTsServerMemory = 8192,
      },
    },
    vtsls = {
      autoUseWorkspaceTsdk = true,
      experimental = {
        completion = {
          enableServerSideFuzzyMatch = true,
        },
      },
    },
  },
})

vim.lsp.config("gopls", {
  cmd = { "gopls", "-remote=auto" },
  settings = {
    gopls = {
      directoryFilters = {
        "-.git",
        "-.vscode",
        "-.idea",
        "-node_modules",
        "-vendor",
      },
      analyses = {
        unusedparams = true,
        fieldalignment = false,
      },
      staticcheck = false,
    },
  },
})

vim.lsp.config("basedpyright", {
  settings = {
    basedpyright = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
        typeCheckingMode = "standard",
      },
    },
    python = {
      pythonPath = vim.fn.filereadable(".venv/bin/python") == 1 and ".venv/bin/python" or "python3",
    },
  },
})

vim.lsp.config("ruff", {})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = {
        globals = { "vim" },
      },
    },
  },
})

vim.lsp.config("nil_ls", {
  settings = {
    ["nil"] = {
      formatting = {
        command = { "nixfmt" },
      },
    },
  },
})

local function find_cmake_compile_commands_dir(root_dir)
  if not root_dir or root_dir == "" then
    return nil
  end
  -- Let clangd's native discovery handle .clangd, project root, and build/
  if
    vim.uv.fs_stat(root_dir .. "/.clangd")
    or vim.uv.fs_stat(root_dir .. "/compile_commands.json")
    or vim.uv.fs_stat(root_dir .. "/build/compile_commands.json")
  then
    return nil
  end

  local candidates = {
    "build/debug",
    "build/Debug",
    "build/release",
    "build/Release",
    "cmake-build-debug",
    "cmake-build-release",
    "out/build",
    "out/build/debug",
    "out/build/release",
  }
  for _, rel in ipairs(candidates) do
    local dir = root_dir .. "/" .. rel
    if vim.uv.fs_stat(dir .. "/compile_commands.json") then
      return dir
    end
  end
  return nil
end

vim.lsp.config("clangd", {
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=iwyu",
    "--completion-style=detailed",
    "--function-arg-placeholders",
    "--fallback-style=llvm",
  },
  root_markers = {
    { "compile_commands.json", ".clangd", "CMakePresets.json" },
    { ".clang-tidy", ".clang-format", "compile_flags.txt" },
    ".git",
  },
  init_options = {
    usePlaceholders = true,
    completeUnimported = true,
    clangdFileStatus = true,
  },
  before_init = function(params, config)
    local compile_db_dir = find_cmake_compile_commands_dir(config.root_dir)
    if compile_db_dir then
      params.initializationOptions = vim.tbl_extend("force", params.initializationOptions or {}, {
        compilationDatabasePath = compile_db_dir,
      })
    end
  end,
})

vim.lsp.enable(lsps)
vim.lsp.enable("nil_ls")

-- local capabilities = require("blink.cmp").get_lsp_capabilities()
-- for _, server in pairs(lsps) do
--   vim.lsp.config[server].setup({ capabilities = capabilities })
-- end

local telescope_builtin = require("telescope.builtin")

local function switch_source_header(client, bufnr)
  local params = vim.lsp.util.make_text_document_params(bufnr)
  client:request("textDocument/switchSourceHeader", params, function(err, result)
    if err then
      vim.notify("clangd switchSourceHeader failed: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    if not result or result == "" then
      vim.notify("Corresponding source/header file cannot be determined", vim.log.levels.INFO)
      return
    end
    vim.cmd.edit(vim.uri_to_fname(result))
  end, bufnr)
end

local function clangd_goto_implementation(client, bufnr)
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  client:request("textDocument/implementation", params, function(err, result)
    if not vim.api.nvim_buf_is_valid(bufnr) or vim.api.nvim_get_current_buf() ~= bufnr then
      return
    end
    if err then
      vim.notify("clangd implementation request failed: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    local has_impl = type(result) == "table" and (result.uri ~= nil or result.targetUri ~= nil or #result > 0)
    if has_impl then
      telescope_builtin.lsp_implementations()
    else
      telescope_builtin.lsp_definitions()
    end
  end, bufnr)
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("socialsalt-lsp-attach", { clear = true }),
  callback = function(event)
    local set_keymap = function(mode, keys, func, desc)
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
    end
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    local clangd = (client and client.name == "clangd" and client) or vim.lsp.get_clients({ bufnr = event.buf, name = "clangd" })[1]

    set_keymap("n", "gd", telescope_builtin.lsp_definitions, "[G]o to [D]efinition")
    set_keymap("n", "gr", telescope_builtin.lsp_references, "[G]o to [R]eferences")
    if clangd then
      set_keymap("n", "gi", function()
        clangd_goto_implementation(clangd, event.buf)
      end, "[G]o to [I]mplementation (fallback to definition)")
      set_keymap("n", "gh", function()
        switch_source_header(clangd, event.buf)
      end, "Switch [H]eader/Source")
    else
      set_keymap("n", "gi", telescope_builtin.lsp_implementations, "[G]o to [I]mplementation")
    end
    set_keymap("n", "<leader>D", telescope_builtin.lsp_type_definitions, "Type [D]efinition")

    -- The following two autocommands are used to highlight references of the
    -- word under your cursor when your cursor rests there for a little while.
    --    See `:help CursorHold` for information about when this is executed
    --
    -- When you move your cursor, the highlights will be cleared (the second autocommand).
    if client and client.server_capabilities.documentHighlightProvider then
      local highlight_augroup = vim.api.nvim_create_augroup("socialsalt-lsp-highlight", { clear = false })

      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd("LspDetach", {
        group = vim.api.nvim_create_augroup("socialsalt-lsp-detach", { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds({ group = "socialsalt-lsp-highlight", buffer = event2.buf })
        end,
      })
    end

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_completion, event.buf) then
      if client.server_capabilities.completionProvider and client.server_capabilities.completionProvider.triggerCharacters then
        local triggers = vim.tbl_filter(function(char)
          return char ~= " "
        end, client.server_capabilities.completionProvider.triggerCharacters)
        client.server_capabilities.completionProvider.triggerCharacters = triggers
      end
      vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
    end

    -- The following autocommand is used to enable inlay hints in your
    -- code, if the language server you are using supports them
    --
    -- This may be unwanted, since they displace some of your code
    if client and client.server_capabilities.inlayHintProvider and vim.lsp.inlay_hint then
      set_keymap("n", "<leader>th", function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
      end, "[T]oggle Inlay [H]ints")
    end

    set_keymap({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ctions")
    set_keymap("n", "<leader>rn", vim.lsp.buf.rename, "[C]ode [R]ename")
    set_keymap("n", "<leader>k", vim.lsp.buf.hover, "Hover Documentation")
    set_keymap("n", "K", vim.lsp.buf.hover, "Hover (alt)")
    set_keymap("n", "gD", vim.lsp.buf.declaration, "[G]o to [D]eclaration")

    if client.name == "terraformls" then
      client.server_capabilities.semanticTokensProvider = false
    end

    if client.name == "markdown_oxide" then
      vim.lsp.semantic_tokens.enable(false, { client_id = client.id })
    end

    if client.name == "ruff" then
      -- Disable hover in favor of basedpyright
      client.server_capabilities.hoverProvider = false
    end
  end,
})
