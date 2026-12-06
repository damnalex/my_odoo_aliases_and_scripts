local ok, err = xpcall(function()
    local project = vim.env.TEST_LSP_PROJECT
    local expected = ({
        python = { 'ruff', 'ty' },
        lua = { 'lua_ls' },
        odoo = { 'odoo_ls' },
    })[project]
    assert(expected, 'Unknown test project: ' .. tostring(project))

    local server_errors, odoo_started, odoo_finished = {}, false, false
    local show_message = vim.lsp.handlers['window/showMessage']
    vim.lsp.handlers['window/showMessage'] = function(error, result, context, config)
        if result and result.type == vim.lsp.protocol.MessageType.Error then
            table.insert(server_errors, result.message)
        end
        return show_message(error, result, context, config)
    end
    vim.lsp.handlers['$Odoo/loadingStatusUpdate'] = function(_, status)
        odoo_started = odoo_started or status == 'start'
        odoo_finished = odoo_finished or (odoo_started and status == 'stop')
    end
    local buf = vim.api.nvim_get_current_buf()
    local clients = {}
    local attached = vim.wait(30000, function()
        for _, name in ipairs(expected) do
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, name = name })) do
                if client.initialized then
                    clients[name] = client
                end
            end
            if not clients[name] then
                return false
            end
        end
        return true
    end, 50)
    assert(attached, 'Language servers did not initialize: ' .. table.concat(expected, ', '))
    assert(vim.fn.exists(':Copilot') == 2, 'Copilot plugin did not load')
    assert(vim.g.clipboard == 'osc52', 'OSC 52 clipboard is not configured')
    assert(require('telescope').extensions.fzf, 'Telescope fzf extension did not load')
    assert(vim.treesitter.highlighter.active[buf], 'Tree-sitter highlighting did not start')

    vim.api.nvim_exec_autocmds('InsertEnter', { buffer = buf })
    local source_found = false
    for _, source in ipairs(require('cmp').get_registered_sources()) do
        source_found = source_found or source.name == 'nvim_lsp'
    end
    assert(source_found, 'LSP completion source is not registered')

    for _, name in ipairs(expected) do
        local client = clients[name]
        assert(client.config.capabilities.textDocument.completion.completionItem.snippetSupport,
            name .. ' did not receive completion capabilities')
        local replied, request_error = false, nil
        client:request('textDocument/hover', {
            textDocument = vim.lsp.util.make_text_document_params(buf),
            position = { line = 0, character = 0 },
        }, function(error)
            replied, request_error = true, error
        end, buf)
        assert(vim.wait(15000, function() return replied end, 50), name .. ' did not respond to hover')
        assert(not request_error, name .. ' hover failed: ' .. vim.inspect(request_error))
    end

    if project == 'odoo' then
        assert(vim.wait(60000, function() return odoo_finished or #server_errors > 0 end, 50),
            'Odoo server did not finish loading the project')
    end
    assert(#server_errors == 0, 'Language server errors: ' .. table.concat(server_errors, '; '))

    if project == 'python' then
        local diagnostics = {}
        local received = vim.wait(30000, function()
            for _, diagnostic in ipairs(vim.diagnostic.get(buf)) do
                diagnostics[(diagnostic.source or ''):lower()] = true
            end
            return diagnostics.ruff and diagnostics.ty
        end, 50)
        assert(received, 'Expected Ruff and ty diagnostics, got ' .. vim.inspect(diagnostics))
    end
    print(project .. ' language servers OK')
end, debug.traceback)

if not ok then
    io.stderr:write(err, '\n')
    vim.cmd('cquit 1')
end
