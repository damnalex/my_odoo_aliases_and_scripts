local ok, err = xpcall(function()
    assert(vim.v.errmsg == '', vim.v.errmsg)
    assert(vim.fn.exists(':Copilot') == 2, 'Copilot plugin did not load')
    assert(require('telescope').extensions.fzf, 'Telescope fzf extension did not load')
    assert(require('cmp_nvim_lsp'), 'LSP completion source did not load')

    local parsers = {
        'c', 'lua', 'vim', 'vimdoc', 'query', 'regex', 'markdown', 'markdown_inline',
        'python', 'javascript', 'sql', 'po', 'xml', 'css', 'scss', 'diff',
        'git_rebase', 'git_config', 'bash', 'yaml',
    }
    local treesitter = require('nvim-treesitter')
    assert(treesitter.install(parsers):wait(600000), 'Tree-sitter parser installation failed')
    local installed = treesitter.get_installed('parsers')
    for _, parser in ipairs(parsers) do
        assert(vim.list_contains(installed, parser), 'Missing Tree-sitter parser: ' .. parser)
    end
end, debug.traceback)

if not ok then
    io.stderr:write(err, '\n')
    vim.cmd('cquit 1')
end
