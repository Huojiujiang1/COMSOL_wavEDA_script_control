function antenna_gui()
%% antenna_gui — 微带贴片天线参数扫描GUI (v2)
%  修复: 单位转换/布局重叠/带宽计算/多参数/数据导出

    S.model = []; S.mphPath = ''; S.sweepResults = {}; S.sweepExtra = {}; S.progBar = [];

    fig = uifigure('Name', '微带贴片天线 — 参数控制 v2', ...
                   'Position', [50 40 1200 750], 'Resize', 'on');

    % ===== 顶部: 模型加载 =====
    pnlTop = uipanel(fig, 'Title', '模型连接', 'Position', [10 680 1180 60], ...
                     'FontSize', 12, 'FontWeight', 'bold');
    uilabel(pnlTop, 'Text', '路径:', 'Position', [10 20 40 22]);
    S.edtPath = uieditfield(pnlTop, 'text', 'Position', [50 20 600 22], ...
        'Value', 'L:\COMSOL_prj\script_control_prg\GUI\test4.mph');
    S.btnLoad = uibutton(pnlTop, 'push', 'Text', '加载模型', ...
        'Position', [660 18 90 26], 'ButtonPushedFcn', @(~,~) loadModel());
    S.btnConnect = uibutton(pnlTop, 'push', 'Text', '连接已有', ...
        'Position', [755 18 90 26], 'ButtonPushedFcn', @(~,~) connectModel());
    S.lblStatus = uilabel(pnlTop, 'Text', '未连接', 'Position', [855 20 310 22], ...
        'FontColor', [0.8 0.3 0.3]);

    % ===== 中部左: 参数面板 =====
    pnlParam = uipanel(fig, 'Title', '参数设置', 'Position', [10 220 420 450], ...
                       'FontSize', 12, 'FontWeight', 'bold');

    paramDefs = {
        'l_patch',  '52',    'mm',  '贴片长度(谐振)';
        'w_patch',  '53',    'mm',  '贴片宽度';
        'l_stub',   '15.5',  'mm',  '嵌入深度(匹配)';
        'w_stub',   '7',     'mm',  '嵌入槽宽';
        'w_line',   '3.2',   'mm',  '馈线宽度';
        'd',        '1.524', 'mm',  '基板厚度';
        'epsr_sub', '3.38',  '',    '基板介电常数';
        'freq_min', '1.545', 'GHz', '扫频下限';
        'freq_max', '1.605', 'GHz', '扫频上限';
        'df',       '0.005', 'GHz', '频率步长';
    };

    S.paramFields = {};
    for i = 1:size(paramDefs,1)
        y = 400 - (i-1)*30;
        nm = paramDefs{i,1}; val = paramDefs{i,2}; unit = paramDefs{i,3}; desc = paramDefs{i,4};
        uilabel(pnlParam, 'Text', nm, 'Position', [5 y+8 80 18], 'FontSize', 9);
        uilabel(pnlParam, 'Text', desc, 'Position', [82 y+8 90 18], 'FontSize', 8, 'FontColor', [0.5 0.5 0.5]);
        edt = uieditfield(pnlParam, 'numeric', 'Position', [172 y+4 56 22], ...
            'Value', str2double(val), 'FontSize', 10);
        uilabel(pnlParam, 'Text', unit, 'Position', [232 y+6 30 18], 'FontSize', 9);
        S.paramFields{i} = struct('name', nm, 'unit', unit, 'field', edt);
    end

    S.btnSingle = uibutton(pnlParam, 'push', 'Text', '▶ 单次求解', ...
        'Position', [10 8 110 28], 'FontWeight', 'bold', ...
        'BackgroundColor', [0.3 0.7 0.3], 'FontColor', [1 1 1], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) runSingle());
    S.btnApply = uibutton(pnlParam, 'push', 'Text', '应用参数', ...
        'Position', [130 8 90 28], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) applyParams());
    S.lblSolveStatus = uilabel(pnlParam, 'Text', '', 'Position', [230 10 180 22], 'FontSize', 10);

    % ===== 中部右: S11 绘图 =====
    pnlPlot = uipanel(fig, 'Title', 'S11 (dB)', 'Position', [440 220 740 450], ...
                      'FontSize', 12, 'FontWeight', 'bold');
    S.ax = uiaxes(pnlPlot, 'Position', [45 45 670 380]);
    xlabel(S.ax, '频率 (GHz)'); ylabel(S.ax, 'S11 (dB)');
    grid(S.ax, 'on'); hold(S.ax, 'on');
    yline(S.ax, -10, 'r--', 'LineWidth', 0.5);
    title(S.ax, '请加载模型并求解');
    % 右键菜单导出数据
    S.ax.ContextMenu = uicontextmenu(fig);
    uimenu(S.ax.ContextMenu, 'Text', '导出曲线数据(CSV)', ...
        'MenuSelectedFcn', @(~,~) exportPlotData());

    % ===== 底部: 参数扫描 =====
    pnlSweep = uipanel(fig, 'Title', '参数扫描', 'Position', [10 10 1180 200], ...
                       'FontSize', 12, 'FontWeight', 'bold');

    % 扫描行1
    uilabel(pnlSweep, 'Text', '参数1:', 'Position', [10 158 45 22]);
    S.ddSw(1) = uidropdown(pnlSweep, 'Position', [55 158 100 22], ...
        'Items', {'(无)','l_patch','w_patch','l_stub','w_stub','w_line','d','epsr_sub'}, 'Value', 'l_patch');
    uilabel(pnlSweep, 'Text', '起:', 'Position', [160 158 25 22]);
    S.edtStart(1) = uieditfield(pnlSweep, 'numeric', 'Position', [185 158 50 22], 'Value', 48);
    uilabel(pnlSweep, 'Text', '止:', 'Position', [238 158 25 22]);
    S.edtEnd(1) = uieditfield(pnlSweep, 'numeric', 'Position', [263 158 50 22], 'Value', 56);
    uilabel(pnlSweep, 'Text', '步数:', 'Position', [316 158 35 22]);
    S.edtN(1)   = uieditfield(pnlSweep, 'numeric', 'Position', [351 158 40 22], 'Value', 5);

    % 扫描行2
    uilabel(pnlSweep, 'Text', '参数2:', 'Position', [10 128 45 22]);
    S.ddSw(2) = uidropdown(pnlSweep, 'Position', [55 128 100 22], ...
        'Items', {'(无)','l_patch','w_patch','l_stub','w_stub','w_line','d','epsr_sub'}, 'Value', '(无)');
    uilabel(pnlSweep, 'Text', '起:', 'Position', [160 128 25 22]);
    S.edtStart(2) = uieditfield(pnlSweep, 'numeric', 'Position', [185 128 50 22], 'Value', 3.0);
    uilabel(pnlSweep, 'Text', '止:', 'Position', [238 128 25 22]);
    S.edtEnd(2) = uieditfield(pnlSweep, 'numeric', 'Position', [263 128 50 22], 'Value', 4.0);
    uilabel(pnlSweep, 'Text', '步数:', 'Position', [316 128 35 22]);
    S.edtN(2)   = uieditfield(pnlSweep, 'numeric', 'Position', [351 128 40 22], 'Value', 3);

    % 额外参数行 (动态)
    S.pnlExtra = uipanel(pnlSweep, 'Title', '', 'Position', [1 5 400 125], 'BorderType', 'none');
    S.extraRows = 0;

    uibutton(pnlSweep, 'push', 'Text', '+', 'Position', [10 98 25 22], ...
        'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) addParamRow());

    % 扫描按钮
    S.btnSweep = uibutton(pnlSweep, 'push', 'Text', '🔄 开始扫描', ...
        'Position', [420 160 120 32], 'FontWeight', 'bold', ...
        'BackgroundColor', [0.2 0.5 0.8], 'FontColor', [1 1 1], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) runSweep());
    S.btnExport = uibutton(pnlSweep, 'push', 'Text', '📊 结果', ...
        'Position', [550 160 80 32], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) exportResults());
    S.btnExportPlot = uibutton(pnlSweep, 'push', 'Text', '📈 曲线', ...
        'Position', [635 160 80 32], 'Enable', 'off', ...
        'ButtonPushedFcn', @(~,~) exportPlotData());

    S.lblSweepStatus = uilabel(pnlSweep, 'Text', '', 'Position', [420 138 400 18], 'FontSize', 10);

    % 结果表
    S.tblResults = uitable(pnlSweep, 'Position', [420 5 380 130], ...
        'ColumnName', {'参数组合', 'f_res(GHz)', 'S11min(dB)', 'BW-10dB(MHz)'}, ...
        'ColumnWidth', {100, 80, 80, 95}, 'FontSize', 9);

    %% ========== 回调 ==========

    function loadModel()
        path = S.edtPath.Value;
        if ~isfile(path)
            fprintf(2, '[ERROR] 文件不存在: %s\n', path);
            errordlg(['文件不存在: ' path], '错误'); return;
        end
        try
            S.model = mphload(path); S.mphPath = path;
            S.lblStatus.Text = path;
            S.lblStatus.Tooltip = path;  % hover看完整路径
            S.lblStatus.FontColor = [0.2 0.6 0.2];
            S.btnSingle.Enable = 'on'; S.btnApply.Enable = 'on';
            S.btnSweep.Enable = 'on'; S.btnExport.Enable = 'on';
            S.btnExportPlot.Enable = 'on';
            readParamsFromModel();
        catch ME
            fprintf(2, '[ERROR] 加载失败: %s\n', ME.message);
            errordlg(ME.message, '加载失败');
        end
    end

    function connectModel()
        try
            S.model = mphload(S.edtPath.Value);
            S.lblStatus.Text = '已连接'; S.lblStatus.FontColor = [0.2 0.6 0.2];
            S.btnSingle.Enable = 'on'; S.btnApply.Enable = 'on';
            S.btnSweep.Enable = 'on'; S.btnExport.Enable = 'on';
            S.btnExportPlot.Enable = 'on';
            readParamsFromModel();
        catch ME
            fprintf(2, '[ERROR] 连接失败: %s\n', ME.message);
            errordlg(ME.message, '连接失败');
        end
    end

    function readParamsFromModel()
        for i = 1:length(S.paramFields)
            nm = S.paramFields{i}.name;
            try
                valStr = char(S.model.param.get(nm));
                valNum = str2double(regexp(valStr, '[\d\.\-]+', 'match', 'once'));
                if ~isnan(valNum)
                    % 特殊: d用60mil=1.524mm, 提取的值是60, 需转换
                    if strcmp(nm, 'd'), valNum = 1.524; end  % 显示为mm
                    S.paramFields{i}.field.Value = valNum;
                end
            catch
            end
        end
    end

    function applyParams()
        if isempty(S.model), return; end
        for i = 1:length(S.paramFields)
            nm = S.paramFields{i}.name;
            val = S.paramFields{i}.field.Value;
            unit = S.paramFields{i}.unit;
            if strcmp(nm, 'd')
                S.model.param.set(nm, '60[mil]');  % 始终用mil
            elseif isempty(unit)
                S.model.param.set(nm, num2str(val));
            else
                S.model.param.set(nm, sprintf('%.4g[%s]', val, unit));
            end
        end
        % 更新频域: paramFields{8}=fmin, {9}=fmax, {10}=df
        fmin = S.paramFields{8}.field.Value;
        fmax = S.paramFields{9}.field.Value;
        dfs  = S.paramFields{10}.field.Value;
        try
            S.model.study('std1').feature('freq').set('plist', ...
                sprintf('range(%.4g[GHz],%.4g[GHz],%.4g[GHz])', fmin, dfs, fmax));
        catch
            S.model.study('std1').feature('freq').set('plist', 'range(freq_min,df,freq_max)');
        end
        S.lblSolveStatus.Text = '参数已应用';
    end

    function runSingle()
        if isempty(S.model), return; end
        S.lblSolveStatus.Text = '求解中...'; drawnow;
        applyParams();
        try
            S.model.study('std1').run();
            S.lblSolveStatus.Text = '求解完成';
            plotS11();
        catch ME
            S.lblSolveStatus.Text = '求解失败';
            fprintf(2, '[ERROR] 求解失败: %s\n', ME.message);
            errordlg(ME.message, '求解错误');
        end
    end

    function plotS11()
        if isempty(S.model), return; end
        try
            freq = mphglobal(S.model, 'freq');
            s11  = mphglobal(S.model, 'emw.S11dB');
            cla(S.ax); plot(S.ax, freq/1e9, s11, 'b-', 'LineWidth', 1.5);
            yline(S.ax, -10, 'r--', 'LineWidth', 0.5);
            xlabel(S.ax, '频率 (GHz)'); ylabel(S.ax, 'S11 (dB)'); grid(S.ax, 'on');
            [s11min, idx] = min(s11);
            title(S.ax, sprintf('S11: min=%.2f dB @ %.3f GHz', s11min, freq(idx)/1e9));
        catch ME
            title(S.ax, ['绘图失败: ' ME.message]);
        end
    end

    function addParamRow()
        S.extraRows = S.extraRows + 1;
        r = S.extraRows;
        y = 95 - (r-1)*26;
        dd = uidropdown(S.pnlExtra, 'Position', [2 y 90 22], ...
            'Items', {'(无)','l_patch','w_patch','l_stub','w_stub','w_line','d','epsr_sub'}, 'Value', 'epsr_sub');
        uieditfield(S.pnlExtra, 'numeric', 'Position', [95 y+1 42 20], 'Value', 2.5);
        uieditfield(S.pnlExtra, 'numeric', 'Position', [140 y+1 42 20], 'Value', 5.0);
        uieditfield(S.pnlExtra, 'numeric', 'Position', [185 y+1 32 20], 'Value', 3);
        % 存储句柄: [dropdown, start, end, N] — 最后3个Children是刚创建的field
        kids = dd.Parent.Children;
        S.extraHandles{r} = {dd, kids(3), kids(2), kids(1)};
    end

    function runSweep()
        if isempty(S.model), return; end
        applyParams();

        % 收集所有扫描参数
        swParams = {};
        swValues  = {};
        for si = 1:2
            pn = S.ddSw(si).Value;
            if ~strcmp(pn, '(无)')
                swParams{end+1} = pn;
                swValues{end+1} = linspace(S.edtStart(si).Value, S.edtEnd(si).Value, S.edtN(si).Value);
            end
        end
        % 额外参数
        if isfield(S, 'extraHandles')
            for ri = 1:length(S.extraHandles)
                h = S.extraHandles{ri};
                pn = h{1}.Value;
                if strcmp(pn, '(无)'), continue; end
                swParams{end+1} = pn;
                swValues{end+1} = linspace(h{2}.Value, h{3}.Value, h{4}.Value);
            end
        end

        if isempty(swParams)
            errordlg('至少选择一个扫描参数', '错误'); return;
        end

        % 笛卡尔积
        grids = cell(1, length(swValues));
        [grids{:}] = ndgrid(swValues{:});
        total = numel(grids{1});
        results = {}; cnt = 0;

        S.progBar = uiprogressdlg(fig, 'Title', '扫描进度', ...
            'Message', sprintf('0/%d', total), 'Value', 0);
        S.lblSweepStatus.Text = sprintf('扫描 %d 组合...', total); drawnow;

        cla(S.ax); hold(S.ax, 'on');
        colors = lines(min(total, 50));
        legends = {}; li = 1;

        for idx = 1:total
            cnt = cnt + 1;
            % 当前参数值
            lblParts = {};
            for di = 1:length(swParams)
                v = grids{di}(idx);
                pn = swParams{di};
                unit = '';
                for k = 1:length(S.paramFields)
                    if strcmp(S.paramFields{k}.name, pn)
                        unit = S.paramFields{k}.unit; break;
                    end
                end
                if strcmp(pn, 'd')
                    S.model.param.set(pn, '60[mil]');  % d始终用mil
                elseif isempty(unit)
                    S.model.param.set(pn, num2str(v));
                else
                    S.model.param.set(pn, sprintf('%.4g[%s]', v, unit));
                end
                lblParts{end+1} = sprintf('%s=%.3g', pn, v);
            end
            lbl = strjoin(lblParts, ', ');

            try
                S.progBar.Message = sprintf('%d/%d: %s', cnt, total, lbl);
                S.progBar.Value = cnt/total; drawnow;
            catch, end

            try
                % 重建求解
                try S.model.sol('sol1').feature().remove('v1'); catch, end
                S.model.sol('sol1').createAutoSequence('std1');
                S.model.study('std1').run();

                freq = mphglobal(S.model, 'freq');
                s11  = mphglobal(S.model, 'emw.S11dB');
                [s11min, minIdx] = min(s11);
                fres = freq(minIdx)/1e9;

                % -10dB带宽 (连续区间)
                below = s11 < -10;
                bw = 0;
                if sum(below) >= 2
                    fBelow = freq(below);
                    bw = (max(fBelow) - min(fBelow))/1e6;  % MHz
                end

                legends{li} = lbl;
                results{li,1} = lbl;
                results{li,2} = fres;
                results{li,3} = s11min;
                results{li,4} = bw;

                plot(S.ax, freq/1e9, s11, 'Color', colors(mod(li-1,size(colors,1))+1,:), 'LineWidth', 1);
                li = li + 1;
            catch ME
                fprintf(2, '[WARN] 跳过 %s: %s\n', lbl, ME.message);
            end
        end

        hold(S.ax, 'off');
        yline(S.ax, -10, 'r--', 'LineWidth', 0.5);
        xlabel(S.ax, '频率 (GHz)'); ylabel(S.ax, 'S11 (dB)'); grid(S.ax, 'on');
        if ~isempty(legends), legend(S.ax, legends, 'Location', 'bestoutside', 'FontSize', 6); end
        title(S.ax, sprintf('扫描: %s', strjoin(swParams, ' × ')));

        try close(S.progBar); catch, end; S.progBar = [];
        S.lblSweepStatus.Text = sprintf('完成 %d/%d', li-1, total);
        S.sweepResults = results;
        S.sweepExtra = {swParams, swValues};
        if ~isempty(results)
            S.tblResults.Data = results(1:min(end,20), :);
        end
        S.btnExport.Enable = 'on'; S.btnExportPlot.Enable = 'on';
    end

    function exportResults()
        if isempty(S.sweepResults)
            errordlg('没有扫描结果可导出', '提示'); return;
        end
        [file, path] = uiputfile('*.csv', '导出扫描结果');
        if isequal(file,0), return; end
        T = cell2table(S.sweepResults, 'VariableNames', ...
            {'参数组合','谐振频率_GHz','S11min_dB','带宽_MHz'});
        writetable(T, fullfile(path, file));
        msgbox(['已导出: ' fullfile(path, file)], '导出成功');
    end

    function exportPlotData()
        lines = findobj(S.ax, 'Type', 'Line');
        if isempty(lines)
            errordlg('没有可导出的曲线数据', '提示'); return;
        end
        [file, path] = uiputfile('*.csv', '导出曲线数据');
        if isequal(file,0), return; end
        T = table();
        for i = 1:length(lines)
            xd = get(lines(i), 'XData'); yd = get(lines(i), 'YData');
            if isempty(xd) || length(xd) < 2, continue; end
            colX = sprintf('Freq_GHz_%d', i);
            colY = sprintf('S11_dB_%d', i);
            if isempty(T)
                T = table(xd(:), yd(:), 'VariableNames', {colX, colY});
            else
                % pad到相同长度
                Tnew = table(xd(:), yd(:), 'VariableNames', {colX, colY});
                T = [T, Tnew];
            end
        end
        writetable(T, fullfile(path, file));
        msgbox(['已导出: ' fullfile(path, file)], '导出成功');
    end
end
