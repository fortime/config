set mouse=
colorscheme PaperColorSlim
if !has('gui_running')
    hi Normal guibg=NONE ctermbg=NONE
endif

lua <<EOF
    local ELLIPSIS_CHAR = '…'
    local MAX_LABEL_WIDTH = 20
    local MAX_MENU_WIDTH = 40

    local cmp = require('cmp')
    local editorconfig = require('editorconfig')
    local codecompanion = require('codecompanion')
    local render_markdown = require('render-markdown')
    local cmp_nvim_ultisnips_mappings = require('cmp_nvim_ultisnips.mappings')
    local copilot = require('copilot')
    local copilot_cmp = require('copilot_cmp')
    local copilot_cmp_comparators = require('copilot_cmp.comparators')
    local cmp_lsp_rs_comparators = require('cmp_lsp_rs.comparators')

    local t = function(str)
        return vim.api.nvim_replace_termcodes(str, true, true, true)
    end

    -- config render-markdown
    render_markdown.setup({
        file_types = { 'markdown', 'codecompanion' },
    })

    copilot_cmp.setup()

    -- config copilot
    copilot.setup({
        suggestion = { enabled = false },
        panel = { enabled = false },
        should_attach = function(_, bufname)
            if vim.env.COPILOT_DISABLED == 'true' then
                return false
            end
            local abspath = vim.fs.abspath(bufname)
            local filename = vim.fs.basename(abspath)
            -- ignore all file starts with .
            if string.match(filename, '^%..*') then
                return false
            elseif string.match(abspath, '^/etc/.*') then
                return false
            elseif string.match(abspath, '^/run/.*') then
                return false
            elseif string.match(abspath, '^/var/run/.*') then
                return false
            end

            return true
        end,
        server_opts_overrides = {
            settings = {
                telemetry = {
                    telemetryLevel = "off",
                },
            },
        },
    })

    local default_cmp_comparators = {
        -- copilot_cmp_comparators.prioritize,
        copilot_cmp_comparators.prioritize,

        -- Below is the default comparitor list and order for nvim-cmp
        cmp.config.compare.offset,
        -- cmp.config.compare.scopes, --this is commented in nvim-cmp too
        cmp.config.compare.exact,
        cmp.config.compare.score,
        cmp.config.compare.recently_used,
        -- cmp.config.compare.locality,
        -- cmp.config.compare.kind,
        cmp.config.compare.sort_text,
        cmp.config.compare.length,
        -- cmp.config.compare.order,
    }

    -- config cmp
    cmp.setup({
        snippet = {
            expand = function(args)
                vim.fn["UltiSnips#Anon"](args.body)
            end,
        },
        window = {
            --completion = cmp.config.window.bordered(),
            --documentation = cmp.config.window.bordered(),
        },
        mapping = cmp.mapping.preset.insert({
            ['<C-e>'] = cmp.mapping.scroll_docs(3),
            ['<C-y>'] = cmp.mapping.scroll_docs(-3),
            ['<CR>'] = cmp.mapping.confirm({ select = true, behavior = cmp.ConfirmBehavior.Insert }),
            ['<C-n>'] = {
                i = function(fallback)
                    if cmp.visible() then
                        cmp.select_next_item({ behavior = cmp.SelectBehavior.Select })
                    else
                        cmp.complete()
                    end
                end,
            },
            ['<C-p>'] = {
                i = function(fallback)
                    if cmp.visible() then
                        cmp.select_prev_item({ behavior = cmp.SelectBehavior.Select })
                    else
                        cmp.complete()
                    end
                end,
            },
            ["<Tab>"] = {
                i = function(fallback)
                    cmp_nvim_ultisnips_mappings.expand_or_jump_forwards(fallback)
                end,
            },
            ["<S-Tab>"] = {
                i = function(fallback)
                    cmp_nvim_ultisnips_mappings.jump_backwards(fallback)
                end,
            },
            -- A workaround to trigger copilot completion manually
            ["<M-n>"] = {
                i = function(fallback)
                    cmp.complete()
                end,
            },
        }),
        sources = cmp.config.sources({
            -- if it is too short, other sources won't be shown
            { name = 'copilot', keyword_length = 2 },
            { name = 'nvim_lsp', keyword_length = 2 },
            { name = 'nvim_lsp_signature_help' },
            { name = 'ultisnips', keyword_length = 1 },
            { name = 'path', keyword_length = 3 },
            { name = 'buffer', keyword_length = 3 },
            { name = 'render-markdown' },
        }),
        formatting = {
            format = function(entry, vim_item)
                local label = vim_item.abbr
                local truncated_label = vim.fn.strcharpart(label, 0, MAX_LABEL_WIDTH)
                if truncated_label ~= label then
                    vim_item.abbr = truncated_label .. ELLIPSIS_CHAR
                end
                local menu = vim_item.menu
                if menu ~= nil then
                    local truncated_menu = vim.fn.strcharpart(menu, 0, MAX_MENU_WIDTH)
                    if truncated_menu ~= menu then
                        vim_item.menu = truncated_menu .. ELLIPSIS_CHAR
                    end
                end
                return vim_item
            end,
        },
        sorting = {
            priority_weight = 2,
            comparators = default_cmp_comparators,
        }
    })

    --rust_cmp_comparator = function(entry1, entry2)
    --end
    local rust_cmp_comparators = {
        copilot_cmp_comparators.prioritize,
        cmp.config.compare.exact,
        cmp.config.compare.score,
        cmp_lsp_rs_comparators.inscope_inherent_import,
        cmp_lsp_rs_comparators.sort_by_label_but_underscore_last,
    }
    cmp.setup.filetype({ "rust" }, {
        sorting = {
            priority_weight = 2,
            comparators = rust_cmp_comparators,
        },
    })

    -- create LspHelper
    vim.api.nvim_create_user_command(
        'LspHelper',
        function(info)
            local sub_command = info.fargs[1]
            if sub_command == 'GoToDefinition' then
                vim.lsp.buf.definition()
            elseif sub_command == 'GoToDeclaration' then
                vim.lsp.buf.declaration()
            elseif sub_command == 'GoToImplementation' then
                vim.lsp.buf.implementation()
            elseif sub_command == 'GoToReferences' then
                vim.lsp.buf.references()
            elseif sub_command == 'GoToType' then
                vim.lsp.buf.type_definition()
            elseif sub_command == 'GoTo' then
                vim.lsp.buf.definition()
            elseif sub_command == 'FixIt' then
                vim.lsp.buf.code_action()
            elseif sub_command == 'CallHierarchy' then
                vim.cmd.Telescope({ args = { 'hierarchy', 'incoming_calls' } })
            elseif sub_command == 'Rename' then
                vim.lsp.buf.rename(info.fargs[2])
            elseif sub_command == 'Toggle' then
                if vim.b.cmp_enabled == nil then
                    vim.b.cmp_enabled = true
                end
                if vim.b.cmp_enabled then
                    cmp.setup.buffer { enabled = false }
                    vim.b.cmp_enabled = false
                else
                    cmp.setup.buffer { enabled = true }
                    vim.b.cmp_enabled = true
                end
            elseif sub_command == 'Restart' then
                local bufnr = vim.api.nvim_get_current_buf()
                local clients = vim.lsp.get_clients({ bufnr = bufnr })
                local client_names = {}
                for _, client in ipairs(clients) do
                    if not (vim.lsp.config[client.name] == nil) then
                        client_names[client.name] = true
                        vim.cmd.lsp({ args = { 'restart', client.name } })
                    end
                end
                -- Make sure all lsp clients are started
                vim.cmd.doautocmd('nvim.lsp.enable FileType')

                local timer = assert(vim.uv.new_timer())
                timer:start(500, 0, function()
                    local new_clients = vim.lsp.get_clients({ bufnr = bufnr })
                    for _, client in ipairs(new_clients) do
                        if not (vim.lsp.config[client.name] == nil) and not client_names[client.name] then
                            client_names[client.name] = true
                            -- trigger attaching to all related buffers
                            vim.schedule_wrap(function(x)
                                vim.cmd.lsp({ args = { 'enable', x } })
                            end)(client.name)
                        end
                    end
                end)
            elseif sub_command == 'Info' then
                vim.cmd.checkhealth({ args = { 'vim.lsp' } })
            elseif sub_command == 'ShowDiags' then
                vim.diagnostic.setloclist()
            end
        end,
        {
            desc = 'Create LspHelper to unify my mappings both in vim and nvim',
            nargs = '+',
            complete = 'customlist,v:lua.vim.fn.LspHelperSubCommands',
        })

    -- config lsp format
    vim.api.nvim_create_user_command(
        'CustomizedAutoformat',
        function()
            if vim.b.format_supported then
                vim.lsp.buf.format({ async = false })
            else
                vim.cmd('Autoformat')
            end
        end,
        { desc = 'Call lsp format if it is supported' })

    local group = vim.api.nvim_create_augroup("my.lsp", { clear = true })

    -- set lsp capabilities
    vim.api.nvim_create_autocmd('LspAttach', {
        group = group,
        callback = function(args)
            local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
            if client:supports_method('textDocument/formatting') then
                vim.b.format_supported = true
            end
        end
    })

    -- show diagnostic on hold
    vim.api.nvim_create_autocmd('CursorHold', {
        group = group,
        pattern = "*",
        callback = function(args)
            -- check if there is any floating window
            for _, winid in pairs(vim.api.nvim_tabpage_list_wins(0)) do
                if vim.api.nvim_win_get_config(winid).zindex then
                    return
                end
            end
            vim.diagnostic.open_float(0, {
                scope = "cursor",
                focusable = false,
                close_events = {
                    "CursorMoved",
                    "CursorMovedI",
                    "BufHidden",
                    "InsertCharPre",
                    "WinLeave",
                },
            })
        end
    })

    editorconfig.properties.lsp_clients_with_opts = function(bufnr, val, opts)
        if not val then
            return
        end
        local lsp_clients_with_opts = vim.json.decode(val)
        for lsp_client, opts in pairs(lsp_clients_with_opts) do
            local enabled = (opts.enabled == nil) or opts.enabled
            if not enabled then
                goto continue
            end
            local nvim_opts = opts.nvim
            if nvim_opts == nil then
                nvim_opts = opts.default
            end
            if nvim_opts then
                vim.lsp.config(lsp_client, nvim_opts)
            end
            local clients = vim.lsp.get_clients({ name = lsp_client })
            if #clients == 0 then
                vim.lsp.enable(lsp_client)
                -- trigger a event to start client
                vim.cmd.doautocmd('nvim.lsp.enable FileType')
            end
            ::continue::
        end
    end
EOF

" neovim terminal uses vim mapping {{{
tnoremap <C-W>N <C-\><C-N>
tnoremap <C-W>h <C-\><C-N><C-W>h
tnoremap <C-W>j <C-\><C-N><C-W>j
tnoremap <C-W>k <C-\><C-N><C-W>k
tnoremap <C-W>l <C-\><C-N><C-W>l
tnoremap <C-W>H <C-\><C-N><C-W>H
tnoremap <C-W>J <C-\><C-N><C-W>J
tnoremap <C-W>K <C-\><C-N><C-W>K
tnoremap <C-W>L <C-\><C-N><C-W>L
tnoremap <C-W>= <C-\><C-N><C-W>=
" }}}

" use the same way to open terminal {{{
command! Sterm :split|terminal
autocmd TermOpen * startinsert
" }}}
