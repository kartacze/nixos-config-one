{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.veritas.configs.nixvim;

in
{
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      eslint_d
      stylelint
    ];

    programs.nixvim = {
      diagnostic.settings = {
        virtual_text = true;
        signs = true;
        underline = true;
      };

      plugins = {
        nix.enable = true;

        lsp-signature.enable = true;

        # linters configuration
        # nvim-lint
        lint = {
          enable = true;

          autoCmd = {
            event = [
              "BufWritePost"
              "BufReadPost"
              "BufNewFile"
              "BufNew"
              "FileType"
            ];
            # eslint_d resolves eslint from its cwd; falling back to the bundled
            # one fails on Nix (it writes daemon state into the read-only store).
            callback.__raw = # Lua
              ''
                function(args)
                  local file = vim.api.nvim_buf_get_name(args.buf)
                  local cwd
                  if file ~= "" then
                    for dir in vim.fs.parents(file) do
                      if vim.uv.fs_stat(dir .. "/node_modules/eslint/package.json") then
                        cwd = dir
                        break
                      end
                    end
                  end
                  require("lint").try_lint(nil, { cwd = cwd })
                end
              '';
          };

          lintersByFt = {
            javascript = [
              "eslint_d"
            ];
            typescript = [
              "eslint_d"
            ];
            javascriptreact = [
              "eslint_d"
            ];
            typescriptreact = [
              "eslint_d"
            ];
            markdown = [
              "vale"
            ];
            css = [
              "stylelint"
            ];
            scss = [
              "stylelint"
            ];
          };

        };

        # formatters configuration
        conform-nvim = {
          enable = true;

          autoInstall.enable = false;
          settings = {
            formatters_by_ft = {
              lua = [ "stylua" ];
              nix = [ "nixfmt" ];
              python = [
                "isort"
                "black"
              ];
              # python = [ "black" ];
              bash = [
                "shellharden"
                "shfmt"
              ];
              cpp = [ "clang_format" ];
              zig = [ "zigfmt" ];
              typescript = {
                __unkeyed-1 = "prettierd";
                __unkeyed-2 = "prettier";
                timeout_ms = 2000;
                stop_after_first = true;
              };
              typescriptreact = {
                __unkeyed-1 = "prettierd";
                __unkeyed-2 = "prettier";
                timeout_ms = 2000;
                stop_after_first = true;
              };
              javascript = {
                __unkeyed-1 = "prettierd";
                __unkeyed-2 = "prettier";
                timeout_ms = 2000;
                stop_after_first = true;
              };
              javascriptreact = {
                __unkeyed-1 = "prettierd";
                __unkeyed-2 = "prettier";
                timeout_ms = 2000;
                stop_after_first = true;
              };
              "_" = [
                "squeeze_blanks"
                "trim_whitespace"
                "trim_newlines"
              ];
            };
            format_on_save = # Lua
              ''
                function(bufnr)
                  print(bufnr)

                  if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
                    return
                  end

                  -- if slow_format_filetypes[vim.bo[bufnr].filetype] then
                  --   return
                  -- end
                  --
                  -- local function on_format(err)
                  --   if err and err:match("timeout$") then
                  --     slow_format_filetypes[vim.bo[bufnr].filetype] = true
                  --   end
                  -- end

                  return { timeout_ms = 1000, lsp_fallback = true }, on_format
                 end
              '';
            format_after_save = # Lua
              ''
                function(bufnr)
                  if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
                    return
                  end

                  -- if not slow_format_filetypes[vim.bo[bufnr].filetype] then
                  --   return
                  -- end

                  return { lsp_fallback = true }
                end
              '';
            log_level = "warn";
            notify_on_error = true;
            notify_no_formatters = true;
            formatters = {
              prettierd = {
                command = lib.getExe pkgs.prettierd;
              };
              prettier = {
                command = lib.getExe pkgs.prettier;
              };
              black = {
                command = lib.getExe pkgs.black;
              };
              nixfmt = {
                command = lib.getExe pkgs.nixfmt;
              };
              stylua = {
                command = lib.getExe pkgs.stylua;
              };
              shfmt = {
                command = lib.getExe pkgs.shfmt;
              };
              shellharden = {
                command = lib.getExe pkgs.shellharden;
              };
              squeeze_blanks = {
                command = lib.getExe' pkgs.coreutils "cat";
              };
            };
          };
        };

        lsp = {
          enable = true;
          servers = {
            cssls = {
              enable = true;
            };

            ts_ls = {
              enable = true;
              packageFallback = true;
              settings = {
                single_file_support = false;
              };
            };
            # denols = {
            #   enable = true;
            #   rootDir = ''
            #     require('lspconfig').util.root_pattern("deno.json", "deno.jsonc")
            #   '';
            #
            # };
            lua_ls.enable = true;
            # kotlin_language_server.enable = true;

            tailwindcss = {
              enable = true;
              extraOptions = {
                userLanguages = {
                  elixir = "html-eex";
                  eelixir = "html-eex";
                  heex = "html-eex";
                };
              };
            };

            nixd.enable = true;
            zls.enable = true;
            elixirls.enable = true;
            # eslint.enable = true;
            # eslint.enable = true;
            # eslint.autostart = true;
            html.enable = true;
            astro.enable = true;
            # biome.enable = true;
            # nil_ls.enable = true;
            pyright.enable = true;
          };
          keymaps = {
            diagnostic = {
              "]d" = "goto_next";
              "[d" = "goto_prev";
            };
            lspBuf = {
              K = "hover";
              gi = "implementation";
              gt = "type_definition";
              gca = "code_action";
              mr = "rename";
            };
          };
        };
      };
    };
  };
}
