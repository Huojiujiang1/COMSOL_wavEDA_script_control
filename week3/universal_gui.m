function universal_gui()
%% universal_gui — 通用 COMSOL 参数扫描 GUI v2
%  优化布局: 日志移到右侧, 间距加大避免重叠

    S = struct(); S.model = []; S.mphPath = ''; S.sweepResults = {}; S.progBar = [];
    S.exprList = {};

    fig = uifigure('Name', 'COMSOL 通用参数扫描 v2.0', ...
        'Position', [20 20 1280 800], 'Resize', 'on');

    % ===== 顶部: 模型加载 (0 overlap) =====
    uipanel(fig, 'Title', '模型连接', 'Position', [5 740 1270 55], ...
            'FontSize', 12, 'FontWeight', 'bold');
    uilabel(fig, 'Text', '路径:', 'Position', [15 755 35 22]);
    S.edtPath = uieditfield(fig, 'text', 'Position', [52 755 820 22], 'Value', '');
    S.btnBrowse = uibutton(fig, 'push', 'Text', '浏览', ...
        'Position', [878 753 60 26], 'ButtonPushedFcn', @(~,~) browseModel());
    S.btnLoad = uibutton(fig, 'push', 'Text', '加载模型', ...
        'Position', [943 753 90 26], 'FontWeight', 'bold', ...
        'ButtonPushedFcn', @(~,~) loadModel());
    S.lblStatus = uilabel(fig, 'Text', '请加载模型', 'Position', [1040 755 230 22], ...
        'FontColor', [0.7 0.3 0.3]);

    % ===== 左列: 参数面板 =====
    pnlParam = uipanel(fig, 'Title', '模型参数', ...
        'Position', [5 230 330 505], 'FontSize', 11, 'FontWeight', 'bold');
    S.scrollParams = uipanel(pnlParam, 'Position', [2 2 326 478], ...
        'Scrollable', 'on', 'Title', '');
    S.paramFields = {};

    % ===== 右列: 绘图区 =====
    pnlPlot = uipanel(fig, 'Title', '结果绘图', ...
        'Position', [340 340 935 395], 'FontSize', 11, 'FontWeight', 'bold');
    S.ax = uiaxes(pnlPlot, 'Position', [10 5 775 365]);
    xlabel(S.ax, '频率/自变量'); ylabel(S.ax, '值');
    grid(S.ax, 'on'); hold(S.ax, 'on');
    title(S.ax, '加载模型后求解即可显示');

    % 曲线表达式控制 (右侧)
    uilabel(pnlPlot, 'Text', '曲线表达式:', 'Position', [795 340 80 18], 'FontSize', 9);
    S.edtExpr = uieditfield(pnlPlot, 'text', 'Position', [795 315 130 22], ...
        'Value', 'emw.S11dB', 'FontSize', 9);
    uibutton(pnlPlot, 'push', 'Text', '+ 添加', ...
        'Position', [795 288 60 24], 'FontSize', 9, ...
        'ButtonPushedFcn', @(~,~) addExpression());
    uibutton(pnlPlot, 'push', 'Text', '- 删除', ...
        'Position', [860 288 65 24], 'FontSize', 9, ...
        'ButtonPushedFcn', @(~,~) removeExpression());
    S.lstExpr = uilistbox(pnlPlot, 'Position', [795 170 130 112], ...
        'Items', {}, 'FontSize', 9);
    uilabel(pnlPlot, 'Text', '参考线:', 'Position', [795 145 50 16], 'FontSize', 9);
    S.edtRef = uieditfield(pnlPlot, 'numeric', 'Position', [845 143 45 18], 'Value', -10);
    S.chkRef = uicheckbox(pnlPlot, 'Text', '显示', 'Position', [895 143 45 18], 'Value', 1);
    uibutton(pnlPlot, 'push', 'Text', '📈 导出曲线', ...
        'Position', [795 115 130 24], 'FontSize', 9, ...
        'ButtonPushedFcn', @(~,~) exportPlotData());

    % ===== 中栏: 按钮条 =====
    uipanel(fig, 'Title', '', 'Position', [5 195 1270 32], 'BorderType', 'none');
    S.btnSingle = uibutton(fig, 'push', 'Text', '▶ 求解', ...
        'Position', [10 196 90 30], 'FontWeight', 'bold', ...
        'BackgroundColor', [0.25 0.65 0.25], 'FontColor', [1 1 1], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) runSingle());
    S.btnApply = uibutton(fig, 'push', 'Text', '应用参数', ...
        'Position', [105 196 75 30], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) applyParams());
    S.btnSweep  = uibutton(fig, 'push', 'Text', '🔄 参数扫描', ...
        'Position', [185 196 100 30], 'FontWeight', 'bold', ...
        'BackgroundColor', [0.2 0.5 0.8], 'FontColor', [1 1 1], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) runSweep());
    S.btnExport = uibutton(fig, 'push', 'Text', '📊 导出CSV', ...
        'Position', [290 196 90 30], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) exportResults());
    S.btnClear  = uibutton(fig, 'push', 'Text', '🗑 清图', ...
        'Position', [385 196 60 30], 'ButtonPushedFcn', @(~,~) clearPlot());
    S.lblSolveStatus = uilabel(fig, 'Text', '就绪', 'Position', [455 200 300 18], 'FontSize', 10);

    % ===== 左下: 参数扫描 =====
    pnlSweep = uipanel(fig, 'Title', '参数扫描', ...
        'Position', [5 5 330 185], 'FontSize', 11, 'FontWeight', 'bold');

    S.ddSwLabel = uilabel(pnlSweep, 'Text', '(加载模型后自动填充)', ...
        'Position', [5 160 320 16], 'FontSize', 8, 'FontColor', [0.5 0.5 0.5]);

    uilabel(pnlSweep, 'Text', 'P1:', 'Position', [5 140 25 22]);
    S.ddSw(1) = uidropdown(pnlSweep, 'Position', [30 140 100 22], ...
        'Items', {'(无)'}, 'Value', '(无)');
    uilabel(pnlSweep, 'Text', '起', 'Position', [133 140 18 22]);
    S.edtStart(1) = uieditfield(pnlSweep, 'numeric', 'Position', [152 140 50 22], 'Value', 1);
    uilabel(pnlSweep, 'Text', '止', 'Position', [204 140 18 22]);
    S.edtEnd(1) = uieditfield(pnlSweep, 'numeric', 'Position', [223 140 50 22], 'Value', 10);
    uilabel(pnlSweep, 'Text', '步', 'Position', [275 140 18 22]);
    S.edtN(1) = uieditfield(pnlSweep, 'numeric', 'Position', [294 140 30 22], 'Value', 3);

    uilabel(pnlSweep, 'Text', 'P2:', 'Position', [5 112 25 22]);
    S.ddSw(2) = uidropdown(pnlSweep, 'Position', [30 112 100 22], ...
        'Items', {'(无)'}, 'Value', '(无)');
    uilabel(pnlSweep, 'Text', '起', 'Position', [133 112 18 22]);
    S.edtStart(2) = uieditfield(pnlSweep, 'numeric', 'Position', [152 112 50 22], 'Value', 1);
    uilabel(pnlSweep, 'Text', '止', 'Position', [204 112 18 22]);
    S.edtEnd(2) = uieditfield(pnlSweep, 'numeric', 'Position', [223 112 50 22], 'Value', 10);
    uilabel(pnlSweep, 'Text', '步', 'Position', [275 112 18 22]);
    S.edtN(2) = uieditfield(pnlSweep, 'numeric', 'Position', [294 112 30 22], 'Value', 3);

    % 额外参数
    S.pnlExtra = uipanel(pnlSweep, 'Position', [2 5 326 78], 'BorderType', 'none');
    S.extraRows = 0;
    uibutton(pnlSweep, 'push', 'Text', '+', 'Position', [5 85 22 20], ...
        'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) addParamRow());

    % ===== 右下列: 日志 + 结果表 =====
    tblLog = uipanel(fig, 'Title', '', 'Position', [340 5 935 185], 'BorderType', 'none');

    S.logArea = uitextarea(tblLog, 'Position', [2 2 480 180], 'Editable', 'off', 'FontSize', 9);
    logLine('=== COMSOL 通用参数扫描 GUI v2.0 ===');

    S.tblResults = uitable(tblLog, 'Position', [488 2 445 180], ...
        'ColumnName', {'参数组合', '结果'}, ...
        'ColumnWidth', {120, 300}, 'FontSize', 9);

    %% ========== 工具函数 ==========
    function logLine(msg)
        t = char(datetime('now', 'Format', 'HH:mm:ss'));
        S.logArea.Value = [S.logArea.Value; ['[' t '] ' msg]];
        drawnow;
    end

    %% ========== 回调 ==========
    function browseModel()
        [file, path] = uigetfile('*.mph', '选择 COMSOL 模型');
        if isequal(file,0), return; end
        S.edtPath.Value = fullfile(path, file);
    end

    function loadModel()
        path = S.edtPath.Value;
        if isempty(path) || ~isfile(path)
            errordlg(['文件不存在: ' path], '错误'); return;
        end
        try
            S.model = mphload(path); S.mphPath = path;
            S.lblStatus.Text = path; S.lblStatus.Tooltip = path;
            S.lblStatus.FontColor = [0.2 0.6 0.2];
            S.btnSingle.Enable = 'on'; S.btnApply.Enable = 'on';
            S.btnSweep.Enable = 'on'; S.btnExport.Enable = 'on';
            logLine(['加载: ' path]);
            try
                logLine(['标签: ' char(S.model.tag)]);
            catch, end
            readParamsFromModel();
        catch ME
            fprintf(2, '[ERROR] %s\n', ME.message);
            errordlg(ME.message, '加载失败');
        end
    end

    function readParamsFromModel()
        for i = 1:length(S.paramFields)
            try delete(S.paramFields{i}.row); catch, end
        end
        S.paramFields = {};
        paramNames = {};
        try paramNames = cell(S.model.param.varnames()); catch
            try paramNames = cell(S.model.param.getNames()); catch, end
        end

        yTop = 465; paramItems = {'(无)'};
        for i = 1:length(paramNames)
            nm = strtrim(paramNames{i}); if isempty(nm), continue; end
            try
                valStr = char(S.model.param.get(nm));
                valNum = str2double(regexp(valStr, '[\d\.\-]+', 'match', 'once'));
            catch, valNum = 1; end
            if isnan(valNum), valNum = 1; end
            y = yTop - (i-1)*30;
            lbl = uilabel(S.scrollParams, 'Text', nm, 'Position', [3 y+8 115 16], 'FontSize', 9);
            edt = uieditfield(S.scrollParams, 'numeric', 'Position', [120 y+4 55 20], ...
                'Value', valNum, 'FontSize', 10);
            btnR = uibutton(S.scrollParams, 'push', 'Text', '↺', ...
                'Position', [178 y+4 22 20], 'FontSize', 7, ...
                'Tooltip', '重置', 'ButtonPushedFcn', @(~,~) resetParam(nm, edt));
            S.paramFields{i} = struct('name', nm, 'field', edt, 'row', [lbl edt btnR]);
            paramItems{end+1} = nm;
        end
        S.ddSw(1).Items = paramItems; S.ddSw(2).Items = paramItems;
        S.ddSwLabel.Text = sprintf('已读取 %d 参数', length(paramNames));
        S.ddSwLabel.FontColor = [0.2 0.5 0.2];
        logLine(sprintf('读取 %d 个参数', length(paramNames)));
        if isempty(S.exprList), addExprToList('emw.S11dB'); end
    end

    function resetParam(nm, edt)
        try
            v = char(S.model.param.get(nm));
            n = str2double(regexp(v, '[\d\.\-]+', 'match', 'once'));
            if ~isnan(n), edt.Value = n; end
        catch, end
    end

    function applyParams()
        if isempty(S.model), return; end
        for i = 1:length(S.paramFields)
            nm = S.paramFields{i}.name;
            v = S.paramFields{i}.field.Value;
            try
                orig = char(S.model.param.get(nm));
                unit = regexp(orig, '\[.*\]', 'match', 'once');
                if ~isempty(unit)
                    S.model.param.set(nm, sprintf('%.6g%s', v, unit));
                else
                    S.model.param.set(nm, num2str(v));
                end
            catch
                S.model.param.set(nm, num2str(v));
            end
        end
    end

    function runSingle()
        if isempty(S.model), return; end
        if isempty(S.exprList), addExprToList('emw.S11dB'); end
        applyParams();
        S.btnSingle.Enable = 'off'; S.lblSolveStatus.Text = '⏳ 求解中...';
        S.lblSolveStatus.FontColor = [0.8 0.5 0];
        logLine('开始求解...'); drawnow;
        S.progBar = uiprogressdlg(fig, 'Title', '求解', 'Message', '请稍候...', 'Indeterminate', 'on');
        try
            t0 = tic; S.model.study('std1').run(); elapsed = toc(t0);
            try close(S.progBar); catch, end; S.progBar = [];
            S.lblSolveStatus.Text = sprintf('✓ 完成 (%.0fs)', elapsed);
            S.lblSolveStatus.FontColor = [0.2 0.6 0.2];
            logLine(sprintf('求解完成 (%.1fs)', elapsed));
            plotAllExpressions();
        catch ME
            try close(S.progBar); catch, end; S.progBar = [];
            S.lblSolveStatus.Text = '✗ 失败'; S.lblSolveStatus.FontColor = [0.8 0.2 0.2];
            logLine(['求解失败: ' ME.message]);
            fprintf(2, '[ERROR] %s\n', ME.message); errordlg(ME.message, '求解错误');
        end
        S.btnSingle.Enable = 'on';
    end

    function addExprToList(expr)
        if any(strcmp(S.exprList, expr)), return; end
        S.exprList{end+1} = expr;
        S.lstExpr.Items = S.exprList; S.lstExpr.Value = expr;
    end

    function addExpression()
        expr = strtrim(S.edtExpr.Value);
        if ~isempty(expr), addExprToList(expr); end
    end

    function removeExpression()
        sel = S.lstExpr.Value; if isempty(sel), return; end
        for s = cellstr(sel), S.exprList(strcmp(S.exprList, s{1})) = []; end
        S.lstExpr.Items = S.exprList;
    end

    function plotAllExpressions()
        if isempty(S.model), return; end
        cla(S.ax); hold(S.ax, 'on');
        colors = lines(length(S.exprList)); legends = {};
        try freq = mphglobal(S.model, 'freq'); xData = freq/1e9; xLabel = '频率 (GHz)';
        catch, xData = 1:10; xLabel = '索引'; end
        for i = 1:length(S.exprList)
            try
                yData = mphglobal(S.model, S.exprList{i});
                plot(S.ax, xData, yData, '-', 'Color', colors(i,:), 'LineWidth', 1.5);
                legends{end+1} = S.exprList{i};
            catch ME, fprintf(2, '[WARN] %s: %s\n', S.exprList{i}, ME.message); end
        end
        hold(S.ax, 'off');
        if S.chkRef.Value, yline(S.ax, S.edtRef.Value, 'k--', 'LineWidth', 0.5); end
        xlabel(S.ax, xLabel); grid(S.ax, 'on');
        if ~isempty(legends), legend(S.ax, legends, 'Location', 'best', 'FontSize', 8); end
        title(S.ax, '求解结果');
    end

    function clearPlot()
        cla(S.ax); title(S.ax, ''); grid(S.ax, 'on');
    end

    function addParamRow()
        S.extraRows = S.extraRows + 1; r = S.extraRows;
        y = 60 - (r-1)*22;
        items = S.ddSw(1).Items;
        dd = uidropdown(S.pnlExtra, 'Position', [2 y 100 20], 'Items', items, 'Value', '(无)');
        uieditfield(S.pnlExtra, 'numeric', 'Position', [105 y+1 42 18], 'Value', 1);
        uieditfield(S.pnlExtra, 'numeric', 'Position', [150 y+1 42 18], 'Value', 10);
        uieditfield(S.pnlExtra, 'numeric', 'Position', [195 y+1 28 18], 'Value', 3);
        if ~isfield(S, 'extraHandles'), S.extraHandles = {}; end
        kids = dd.Parent.Children;
        S.extraHandles{r} = {dd, kids(3), kids(2), kids(1)};
    end

    function runSweep()
        if isempty(S.model), return; end; applyParams();
        if isempty(S.exprList), addExprToList('emw.S11dB'); end
        swParams = {}; swValues = {};
        for si = 1:2
            pn = S.ddSw(si).Value;
            if ~strcmp(pn, '(无)')
                swParams{end+1} = pn;
                swValues{end+1} = linspace(S.edtStart(si).Value, S.edtEnd(si).Value, S.edtN(si).Value);
            end
        end
        if isfield(S, 'extraHandles')
            for ri = 1:length(S.extraHandles)
                h = S.extraHandles{ri}; pn = h{1}.Value;
                if strcmp(pn, '(无)'), continue; end
                swParams{end+1} = pn;
                swValues{end+1} = linspace(h{2}.Value, h{3}.Value, h{4}.Value);
            end
        end
        if isempty(swParams), errordlg('至少选择一个扫描参数', '错误'); return; end
        total = prod(cellfun(@length, swValues));
        logLine(sprintf('扫描: %s, %d 组合', strjoin(swParams, '×'), total));

        [grids{1:length(swValues)}] = ndgrid(swValues{:});
        results = {}; cnt = 0;
        S.progBar = uiprogressdlg(fig, 'Title', '扫描', 'Message', sprintf('0/%d', total), 'Value', 0);
        S.lblSolveStatus.Text = sprintf('扫描 %d 组合...', total); drawnow;

        cla(S.ax); hold(S.ax, 'on');
        colors = lines(min(total, 50)); legends = {}; li = 1;
        for idx = 1:total
            cnt = cnt + 1; lblParts = {};
            for di = 1:length(swParams)
                v = grids{di}(idx); pn = swParams{di};
                try
                    orig = char(S.model.param.get(pn));
                    unit = regexp(orig, '\[.*\]', 'match', 'once');
                    if ~isempty(unit), S.model.param.set(pn, sprintf('%.6g%s', v, unit));
                    else, S.model.param.set(pn, num2str(v)); end
                catch, S.model.param.set(pn, num2str(v)); end
                lblParts{end+1} = sprintf('%s=%.3g', pn, v);
            end
            lbl = strjoin(lblParts, ', ');
            try S.progBar.Message = sprintf('%d/%d: %s', cnt, total, lbl);
                S.progBar.Value = cnt/total; drawnow; catch, end
            try
                try S.model.sol('sol1').feature().remove('v1'); catch, end
                S.model.sol('sol1').createAutoSequence('std1');
                S.model.study('std1').run();
                expr = S.exprList{1}; freq = mphglobal(S.model, 'freq');
                yData = mphglobal(S.model, expr);
                [~, mi] = min(yData); legends{li} = lbl;
                results{li,1} = lbl;
                results{li,2} = sprintf('%s: min=%.2f dB @ %.3f GHz', expr, min(yData), freq(mi)/1e9);
                plot(S.ax, freq/1e9, yData, 'Color', colors(mod(li-1,size(colors,1))+1,:), 'LineWidth', 1);
                li = li + 1;
            catch ME, fprintf(2, '[WARN] %s: %s\n', lbl, ME.message); end
        end
        hold(S.ax, 'off');
        if S.chkRef.Value, yline(S.ax, S.edtRef.Value, 'k--', 'LineWidth', 0.5); end
        xlabel(S.ax, '频率 (GHz)'); grid(S.ax, 'on');
        if ~isempty(legends), legend(S.ax, legends, 'Location', 'bestoutside', 'FontSize', 6); end
        title(S.ax, sprintf('%s: %s', S.exprList{1}, strjoin(swParams, ' × ')));
        try close(S.progBar); catch, end; S.progBar = [];
        S.lblSolveStatus.Text = sprintf('完成 %d/%d', li-1, total);
        logLine(sprintf('扫描完成: %d/%d', li-1, total));
        S.sweepResults = results;
        if ~isempty(results), S.tblResults.Data = results(1:min(end,50), :); end
        S.btnExport.Enable = 'on';
    end

    function exportResults()
        if isempty(S.sweepResults), errordlg('无结果', '提示'); return; end
        [file, path] = uiputfile('*.csv', '导出'); if isequal(file,0), return; end
        T = cell2table(S.sweepResults, 'VariableNames', {'参数','结果'});
        writetable(T, fullfile(path, file));
        msgbox(['已导出: ' fullfile(path, file)], '成功');
    end

    function exportPlotData()
        lines = findobj(S.ax, 'Type', 'Line');
        if isempty(lines), errordlg('无曲线', '提示'); return; end
        [file, path] = uiputfile('*.csv', '导出'); if isequal(file,0), return; end
        T = table();
        for i = 1:length(lines)
            xd = get(lines(i), 'XData'); yd = get(lines(i), 'YData');
            if isempty(xd)||length(xd)<2, continue; end
            Tn = table(xd(:), yd(:), 'VariableNames', {sprintf('X_%d',i), sprintf('Y_%d',i)});
            T = [T, Tn];
        end
        writetable(T, fullfile(path, file));
        msgbox(['已导出: ' fullfile(path, file)], '成功');
    end
end
