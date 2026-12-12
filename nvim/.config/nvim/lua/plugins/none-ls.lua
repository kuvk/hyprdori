return {
  "nvimtools/none-ls.nvim",
  dependencies = {
    "nvimtools/none-ls-extras.nvim",
    "jay-babu/mason-null-ls.nvim",
  },
  config = function()
    require("mason-null-ls").setup({
      ensure_installed = {
        "stylua",
        "prettier",
        "djlint",
        "isort",
        "black",
        "ruff",
        "shfmt",
        "debugpy",
        "cpptools",
        "clang-format",
      },
    })
    local null_ls = require("null-ls")
    local h = require("null-ls.helpers")

    -- ShellCheck's own fixes (quotes, $() for backticks), before shfmt lays the file out. It
    -- runs on a copy next to the file, so the folder's .shellcheckrc applies
    local shellcheck_fix = h.make_builtin({
      name = "shellcheck_fix",
      method = null_ls.methods.FORMATTING,
      filetypes = { "sh", "bash" },
      generator_opts = {
        command = "sh",
        args = {
          "-c",
          'd=$(shellcheck -f diff -- "$1" 2>/dev/null); [ -z "$d" ] || printf "%s\\n" "$d" | patch -s -r - --no-backup-if-mismatch "$1"',
          "sh",
          "$FILENAME",
        },
        to_temp_file = true,
        from_temp_file = true,
      },
      factory = h.formatter_factory,
    })

    null_ls.setup({
      sources = {
        shellcheck_fix,
        -- Four spaces, case patterns indented, as the scripts are written. One-liners of more than
        -- one command ({ a; b; }, a case item's a; b) get lines of their own: shfmt can't keep them
        null_ls.builtins.formatting.shfmt.with({
          filetypes = { "sh", "bash", "zsh" },
          extra_args = function(params)
            local args = { "-i", "4", "-ci" }
            -- From the file name alone (.zshrc) shfmt would read zsh as bash
            if params.ft == "zsh" then
              vim.list_extend(args, { "-ln", "zsh" })
            end
            return args
          end,
        }),
        null_ls.builtins.formatting.stylua.with({
          extra_args = {
            "--indent-type",
            "Spaces",
            "--indent-width",
            "2",
          },
        }),
        -- Jinja formatting setup
        null_ls.builtins.formatting.djlint.with({
          filetypes = { "django", "jinja", "htmldjango" },
          extra_args = {
            "--indent",
            "2",
            "--max-blank-lines",
            "1",
            "--max-attribute-length",
            "20",
            "--profile",
            "jinja",
            "--quiet",
          },
        }),
        null_ls.builtins.diagnostics.djlint.with({ filetypes = { "django", "jinja", "htmldjango" } }),
        -- zsh's own parser: real syntax errors only, the first one in the file
        null_ls.builtins.diagnostics.zsh,
        -- C/C++. Style comes from the project's .clang-format, if it has one
        null_ls.builtins.diagnostics.cppcheck,
        null_ls.builtins.formatting.clang_format,

        -- Prettier
        null_ls.builtins.formatting.prettier.with({
          -- Prettier skips anything in .gitignore by default; only .prettierignore here
          extra_args = { "--ignore-path", ".prettierignore" },
          disabled_filetypes = {
            "htmldjango",
            "jinja",
          },
        }),

        -- Python formatting: isort, then Black. Ruff is a language server (lsp-config.lua)
        null_ls.builtins.formatting.isort,
        null_ls.builtins.formatting.black,
        -- Qt 6's, as /usr/bin/qmlformat is Qt 5's and has no indent option. Four spaces, as the
        -- shell is written (hyprdori-check finds its windows by "    title:")
        null_ls.builtins.formatting.qmlformat.with({
          command = "/usr/lib/qt6/bin/qmlformat",
          extra_args = { "--indent-width", "4" },
        }),

      },
    })
  end,
}
