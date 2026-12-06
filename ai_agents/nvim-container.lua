vim.g.clipboard = 'osc52'
vim.g.copilot_browser = { 'xdg-open' }
vim.g.copilot_version = false

if vim.fn.filereadable('odools.toml') == 1 then
    vim.lsp.config('odoo_ls', {
        cmd = { 'odoo_ls_server', '--stdlib', '/opt/odoo-ls/typeshed/stdlib' },
    })
end

if package.loaded['cmp'] then
    vim.pack.add({
        { src = 'https://github.com/hrsh7th/cmp-nvim-lsp', version = 'cd4ee08a988deb47ac3726f418fb27fe1a95729d' },
    }, { confirm = false, load = true })
    vim.lsp.config('*', { capabilities = require('cmp_nvim_lsp').default_capabilities() })
    require('cmp').setup({
        snippet = { expand = function(args) vim.snippet.expand(args.body) end },
    })
end

local treesitter = package.loaded['nvim-treesitter']
if treesitter then
    vim.api.nvim_create_autocmd('FileType', {
        callback = function(event)
            local lang = vim.treesitter.language.get_lang(event.match) or event.match
            if not vim.list_contains(treesitter.get_installed('parsers'), lang) then
                return
            end
            local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(event.buf))
            if stat and stat.size > 100 * 1024 then
                return
            end
            if vim.treesitter.query.get(lang, 'highlights') then
                vim.treesitter.start(event.buf, lang)
            end
        end,
    })
end
