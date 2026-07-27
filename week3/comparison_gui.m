function comparison_gui()
%% comparison_gui v4 — COMSOL vs WavEDA 对比仿真 (Tab版, 修复加载bug)

    S = struct(); S.workDir = fileparts(mfilename('fullpath'));
    if isempty(S.workDir), S.workDir = pwd; end

    fig = uifigure('Name', 'COMSOL vs WavEDA 对比 v4', ...
        'Position', [5 5 1360 860], 'Resize', 'on');

    %% ===== 顶部: 加载 (始终可见) =====
    uipanel(fig, 'Title', '工程加载', 'Position', [5 780 1350 75], 'FontSize', 12, 'FontWeight', 'bold');
    uilabel(fig, 'Text', 'COMSOL:', 'Position', [15 815 60 22], 'FontColor', [0.2 0.5 0.8], 'FontWeight', 'bold');
    S.edtC = uieditfield(fig, 'text', 'Position', [80 815 450 22], 'Value', '');
    uibutton(fig, 'push', 'Text', '浏览', 'Position', [535 813 45 26], ...
        'ButtonPushedFcn', @(~,~) browseFile(S.edtC, '*.mph'));
    S.btnC = uibutton(fig, 'push', 'Text', '加载COMSOL', 'Position', [585 813 110 26], ...
        'FontWeight', 'bold', 'BackgroundColor', [0.2 0.5 0.8], 'FontColor', [1 1 1], ...
        'ButtonPushedFcn', @(~,~) loadC());
    S.lblC = uilabel(fig, 'Text', '', 'Position', [700 815 630 22], 'FontColor', [0.5 0.5 0.5]);

    uilabel(fig, 'Text', 'WavEDA:', 'Position', [15 788 60 22], 'FontColor', [0.8 0.5 0.2], 'FontWeight', 'bold');
    S.edtTSP = uieditfield(fig, 'text', 'Position', [80 788 380 22], 'Value', '');
    uibutton(fig, 'push', 'Text', '浏览TSP', 'Position', [465 786 55 26], ...
        'ButtonPushedFcn', @(~,~) browseFile(S.edtTSP, '*.tsp'));
    uilabel(fig, 'Text', 'exe:', 'Position', [525 790 25 18], 'FontSize', 8);
    S.edtWExe = uieditfield(fig, 'text', 'Position', [550 788 130 22], ...
        'Value', 'L:\ruanjian\waveda\WavEDA.exe');
    S.btnW = uibutton(fig, 'push', 'Text', '加载WavEDA', 'Position', [685 788 110 26], ...
        'FontWeight', 'bold', 'BackgroundColor', [0.8 0.5 0.2], 'FontColor', [1 1 1], ...
        'ButtonPushedFcn', @(~,~) loadW());
    S.lblW = uilabel(fig, 'Text', '', 'Position', [800 788 530 22], 'FontColor', [0.5 0.5 0.5]);

    %% ===== Tab组 =====
    tg = uitabgroup(fig, 'Position', [5 170 1350 605]);

    tabC = uitab(tg, 'Title', '  COMSOL 仿真  ');
    buildTabC(tabC);

    tabW = uitab(tg, 'Title', '  WavEDA 仿真  ');
    buildTabW(tabW);

    tabV = uitab(tg, 'Title', '  对比分析  ');
    buildTabV(tabV);

    %% ===== 按钮条 =====
    uipanel(fig, 'Title', '', 'Position', [5 135 1350 32], 'BorderType', 'none');
    S.btnJoint = uibutton(fig, 'push', 'Text', '▶ 联合仿真', 'Position', [10 136 110 30], ...
        'FontWeight', 'bold', 'BackgroundColor', [0.25 0.65 0.25], 'FontColor', [1 1 1], ...
        'Enable', 'off', 'ButtonPushedFcn', @(~,~) runJoint());
    uibutton(fig, 'push', 'Text', '🗑 清日志', 'Position', [125 136 70 30], ...
        'ButtonPushedFcn', @(~,~) clearLog());
    S.lblStatus = uilabel(fig, 'Text', '就绪', 'Position', [205 140 500 20]);

    %% ===== 底部: 日志 =====
    S.logArea = uitextarea(fig, 'Position', [5 5 1350 125], 'Editable', 'off', 'FontSize', 9);
    logLine('=== COMSOL vs WavEDA v4 ===');

    %% ===============================================================
    %%  TAB 1: COMSOL
    %% ===============================================================
    function buildTabC(tab)
        pnlP = uipanel(tab, 'Title', 'COMSOL 参数', 'Position', [5 310 330 290], 'FontSize', 11);
        S.pnlCP = pnlP;  % 保存父面板句柄用于重建

        pnlPlot = uipanel(tab, 'Title', 'S参数', 'Position', [340 5 1010 595], 'FontSize', 11);
        S.axC = uiaxes(pnlPlot, 'Position', [10 5 850 535]);
        xlabel(S.axC, 'GHz'); ylabel(S.axC, 'dB'); grid(S.axC, 'on'); hold(S.axC, 'on');
        title(S.axC, 'COMSOL S参数');

        % 曲线选择
        uilabel(pnlPlot, 'Text', '曲线:', 'Position', [870 560 40 18], 'FontSize', 9);
        S.lstExprC = uilistbox(pnlPlot, 'Position', [870 460 130 95], ...
            'Items', {'emw.S11dB', 'emw.S21dB'}, 'FontSize', 9, 'Multiselect', 'on');
        uilabel(pnlPlot, 'Text', '参考线:', 'Position', [870 445 50 16], 'FontSize', 9);
        S.edtRefC = uieditfield(pnlPlot, 'numeric', 'Position', [920 443 45 18], 'Value', -10);
        S.chkRefC = uicheckbox(pnlPlot, 'Text', '显示', 'Position', [870 425 45 18], 'Value', 1);

        % 扫参
        uilabel(pnlPlot, 'Text', '扫参:', 'Position', [870 400 40 16], 'FontSize', 9);
        S.ddCSw = uidropdown(pnlPlot, 'Position', [870 380 130 18], 'Items', {'(无)'}, 'Value', '(无)', 'FontSize', 8);
        uilabel(pnlPlot, 'Text', '起', 'Position', [870 360 18 14], 'FontSize', 8);
        S.edtCStart = uieditfield(pnlPlot, 'numeric', 'Position', [888 359 48 16], 'Value', 1);
        uilabel(pnlPlot, 'Text', '止', 'Position', [938 360 18 14], 'FontSize', 8);
        S.edtCEnd = uieditfield(pnlPlot, 'numeric', 'Position', [956 359 48 16], 'Value', 10);
        uilabel(pnlPlot, 'Text', '步', 'Position', [870 338 18 14], 'FontSize', 8);
        S.edtCN = uieditfield(pnlPlot, 'numeric', 'Position', [888 337 30 16], 'Value', 3);
        % P2
        uilabel(pnlPlot, 'Text', 'P2:', 'Position', [870 315 25 14], 'FontSize', 8);
        S.ddCSw2 = uidropdown(pnlPlot, 'Position', [895 313 105 16], 'Items', {'(无)'}, 'Value', '(无)', 'FontSize', 8);
        uilabel(pnlPlot, 'Text', '起', 'Position', [870 294 18 14], 'FontSize', 8);
        S.edtCStart2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 293 48 16], 'Value', 1);
        uilabel(pnlPlot, 'Text', '止', 'Position', [938 294 18 14], 'FontSize', 8);
        S.edtCEnd2 = uieditfield(pnlPlot, 'numeric', 'Position', [956 293 48 16], 'Value', 10);
        uilabel(pnlPlot, 'Text', '步', 'Position', [870 272 18 14], 'FontSize', 8);
        S.edtCN2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 271 30 16], 'Value', 3);
        % extra panel
        S.pnlExtraC = uipanel(pnlPlot, 'Position', [870 35 130 110], 'BorderType', 'none', 'Title', '');
        S.extraCSw = {}; S.extraCStart = {}; S.extraCEnd = {}; S.extraCN = {};
        S.extraCRows = 0;
        uibutton(pnlPlot, 'push', 'Text', '+参数', 'Position', [870 125 60 18], 'FontSize', 7, ...
            'ButtonPushedFcn', @(~,~) addExtraC());

        S.btnRunC = uibutton(pnlPlot, 'push', 'Text', '▶ 仿真', 'Position', [870 170 130 28], ...
            'FontWeight', 'bold', 'BackgroundColor', [0.2 0.5 0.8], 'FontColor', [1 1 1], ...
            'Enable', 'off', 'ButtonPushedFcn', @(~,~) runC());
        S.btnSwC = uibutton(pnlPlot, 'push', 'Text', '🔄 扫参', 'Position', [870 230 60 24], ...
            'FontSize', 9, 'Enable', 'off', 'ButtonPushedFcn', @(~,~) sweepC());
        uibutton(pnlPlot, 'push', 'Text', '导出', 'Position', [935 230 65 24], ...
            'FontSize', 9, 'ButtonPushedFcn', @(~,~) exportAx(S.axC));

        % 初始参数面板
        S.gridC = uipanel(S.pnlCP, 'Position', [2 2 326 265], 'Title', '');
        uilabel(S.gridC, 'Text', '加载COMSOL后显示参数', 'Position', [5 130 316 20], ...
            'FontColor', [0.5 0.5 0.5], 'HorizontalAlignment', 'center');
    end

    %% ===============================================================
    %%  TAB 2: WavEDA
    %% ===============================================================
    function buildTabW(tab)
        pnlP = uipanel(tab, 'Title', 'WavEDA 参数', 'Position', [5 310 330 290], 'FontSize', 11);
        S.pnlWP = pnlP;

        pnlPlot = uipanel(tab, 'Title', 'S参数', 'Position', [340 5 1010 595], 'FontSize', 11);
        S.axW = uiaxes(pnlPlot, 'Position', [10 5 850 535]);
        xlabel(S.axW, 'GHz'); ylabel(S.axW, 'dB'); grid(S.axW, 'on'); hold(S.axW, 'on');
        title(S.axW, 'WavEDA S参数');

        uilabel(pnlPlot, 'Text', '曲线:', 'Position', [870 560 40 18], 'FontSize', 9);
        S.lstExprW = uilistbox(pnlPlot, 'Position', [870 460 130 95], ...
            'Items', {'S11_dB', 'S21_dB'}, 'FontSize', 9, 'Multiselect', 'on');
        uilabel(pnlPlot, 'Text', '参考线:', 'Position', [870 445 50 16], 'FontSize', 9);
        S.edtRefW = uieditfield(pnlPlot, 'numeric', 'Position', [920 443 45 18], 'Value', -10);
        S.chkRefW = uicheckbox(pnlPlot, 'Text', '显示', 'Position', [870 425 45 18], 'Value', 1);

        uilabel(pnlPlot, 'Text', '扫参:', 'Position', [870 400 40 16], 'FontSize', 9);
        S.ddWSw = uidropdown(pnlPlot, 'Position', [870 380 130 18], 'Items', {'(无)'}, 'Value', '(无)', 'FontSize', 8);
        uilabel(pnlPlot, 'Text', '起', 'Position', [870 360 18 14], 'FontSize', 8);
        S.edtWStart = uieditfield(pnlPlot, 'numeric', 'Position', [888 359 48 16], 'Value', 1);
        uilabel(pnlPlot, 'Text', '止', 'Position', [938 360 18 14], 'FontSize', 8);
        S.edtWEnd = uieditfield(pnlPlot, 'numeric', 'Position', [956 359 48 16], 'Value', 10);
        uilabel(pnlPlot, 'Text', '步', 'Position', [870 338 18 14], 'FontSize', 8);
        S.edtWN = uieditfield(pnlPlot, 'numeric', 'Position', [888 337 30 16], 'Value', 3);

        % P2
        uilabel(pnlPlot, 'Text', 'P2:', 'Position', [870 315 25 14], 'FontSize', 8);
        S.ddWSw2 = uidropdown(pnlPlot, 'Position', [895 313 105 16], 'Items', {'(无)'}, 'Value', '(无)', 'FontSize', 8);
        uilabel(pnlPlot, 'Text', '起', 'Position', [870 294 18 14], 'FontSize', 8);
        S.edtWStart2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 293 48 16], 'Value', 1);
        uilabel(pnlPlot, 'Text', '止', 'Position', [938 294 18 14], 'FontSize', 8);
        S.edtWEnd2 = uieditfield(pnlPlot, 'numeric', 'Position', [956 293 48 16], 'Value', 10);
        uilabel(pnlPlot, 'Text', '步', 'Position', [870 272 18 14], 'FontSize', 8);
        S.edtWN2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 271 30 16], 'Value', 3);
        % extra panel
        S.pnlExtraW = uipanel(pnlPlot, 'Position', [870 35 130 110], 'BorderType', 'none', 'Title', '');
        S.extraWSw = {}; S.extraWStart = {}; S.extraWEnd = {}; S.extraWN = {};
        S.extraWRows = 0;
        uibutton(pnlPlot, 'push', 'Text', '+参数', 'Position', [870 125 60 18], 'FontSize', 7, ...
            'ButtonPushedFcn', @(~,~) addExtraW());
        S.btnRunW = uibutton(pnlPlot, 'push', 'Text', '▶ 仿真', 'Position', [870 170 130 28], ...
            'FontWeight', 'bold', 'BackgroundColor', [0.8 0.5 0.2], 'FontColor', [1 1 1], ...
            'Enable', 'off', 'ButtonPushedFcn', @(~,~) runW());
        S.btnSwW = uibutton(pnlPlot, 'push', 'Text', '🔄 扫参', 'Position', [870 230 60 24], ...
            'FontSize', 9, 'Enable', 'off', 'ButtonPushedFcn', @(~,~) sweepW());
        uibutton(pnlPlot, 'push', 'Text', '导出', 'Position', [935 230 65 24], ...
            'FontSize', 9, 'ButtonPushedFcn', @(~,~) exportAx(S.axW));

        S.gridW = uipanel(S.pnlWP, 'Position', [2 2 326 265], 'Title', '');
        uilabel(S.gridW, 'Text', '加载WavEDA后显示参数', 'Position', [5 130 316 20], ...
            'FontColor', [0.5 0.5 0.5], 'HorizontalAlignment', 'center');
    end

    %% ===============================================================
    %%  TAB 3: 对比
    %% ===============================================================
    function buildTabV(tab)
        S.axV = uiaxes(tab, 'Position', [10 5 1100 540]);
        xlabel(S.axV, 'GHz'); ylabel(S.axV, 'dB'); grid(S.axV, 'on'); hold(S.axV, 'on');
        title(S.axV, 'COMSOL(蓝) vs WavEDA(橙)');

        uilabel(tab, 'Text', '曲线:', 'Position', [1120 560 40 18], 'FontSize', 9);
        S.chkVS11 = uicheckbox(tab, 'Text', 'S11', 'Position', [1120 540 50 18], 'Value', 1);
        S.chkVS21 = uicheckbox(tab, 'Text', 'S21', 'Position', [1120 522 50 18], 'Value', 1);
        S.chkDeltaV = uicheckbox(tab, 'Text', 'Δ', 'Position', [1175 540 40 18], 'Value', 0);
        uibutton(tab, 'push', 'Text', '🔄刷新', 'Position', [1120 490 150 26], ...
            'ButtonPushedFcn', @(~,~) replotCompare());
        uibutton(tab, 'push', 'Text', '📈导出', 'Position', [1120 458 150 26], ...
            'ButtonPushedFcn', @(~,~) exportAx(S.axV));
        S.tblDelta = uitable(tab, 'Position', [1120 50 220 395], ...
            'ColumnName', {'指标', 'C', 'W', 'Δ'}, ...
            'ColumnWidth', {60, 50, 50, 50}, 'FontSize', 8);
    end

    %% ===============================================================
    %%  工具
    %% ===============================================================
    function logLine(msg)
        S.logArea.Value = [char(S.logArea.Value); char(10); ['[' char(datetime('now', 'Format', 'HH:mm:ss')) '] ' msg]]; drawnow;
    end
    function clearLog(), S.logArea.Value = ''; logLine('日志已清空'); end
    function browseFile(edt, filter)
        [f, p] = uigetfile(filter); if isequal(f, 0), return; end; edt.Value = fullfile(p, f);
    end
    function exportAx(ax)
        Ls = findobj(ax, 'Type', 'Line');
        if isempty(Ls), errordlg('无曲线', '提示'); return; end
        [f, p] = uiputfile('*.csv', '导出'); if isequal(f, 0), return; end
        T = table();
        for i = 1:length(Ls)
            xd = get(Ls(i), 'XData'); yd = get(Ls(i), 'YData');
            if isempty(xd) || length(xd) < 2, continue; end
            Tn = table(xd(:), yd(:), 'VariableNames', {sprintf('X_%d', i), sprintf('Y_%d', i)});
            if isempty(T), T = Tn; else, T = [T, Tn]; end
        end
        writetable(T, fullfile(p, f)); msgbox(['已导出: ' fullfile(p, f)], '成功');
    end

    %% ===============================================================
    %%  加载 (⭐修复: 保存父句柄再delete)
    %% ===============================================================
    function loadC()
        path = S.edtC.Value;
        if isempty(path) || ~isfile(path), errordlg('文件不存在', '错误'); return; end
        try
            S.modelC = mphload(path); S.lblC.Text = ['COMSOL: ' path]; S.lblC.Tooltip = path;
            logLine(['COMSOL: ' path]);
            names = {};
            try names = cell(S.modelC.param.varnames()); catch
                try names = cell(S.modelC.param.getNames()); catch, end
            end
            % ⭐ 先保存父面板句柄
            parentPanel = S.gridC.Parent;
            delete(S.gridC);
            S.gridC = uipanel(parentPanel, 'Position', [2 2 326 265], 'Title', '');
            if isempty(names)
                uilabel(S.gridC, 'Text', '无参数变量', 'Position', [5 130 316 20], 'FontColor', [0.5 0.5 0.5]);
                S.fieldsC = {};
            else
                inner = uipanel(S.gridC, 'Scrollable', 'on', 'Title', '');
                n = length(names); inner.Position = [0 0 326 max(260, n*28+5)];
                items = {'(无)'}; S.fieldsC = {};
                for i = 1:n
                    nm = strtrim(names{i}); if isempty(nm), continue; end
                    try vs = char(S.modelC.param.get(nm)); v = str2double(regexp(vs, '[\d.\-]+', 'match', 'once')); catch, v = 1; end
                    if isnan(v), v = 1; end
                    y = n*28 - i*28;
                    uilabel(inner, 'Text', nm, 'Position', [2 y+6 115 16], 'FontSize', 9);
                    edt = uieditfield(inner, 'numeric', 'Position', [120 y+4 45 18], 'Value', v, 'FontSize', 10);
                    S.fieldsC{i} = struct('name', nm, 'field', edt);
                    items{end+1} = nm;
                end
                S.ddCSw.Items = items;
            end
            S.btnRunC.Enable = 'on'; S.btnSwC.Enable = 'on'; S.btnJoint.Enable = 'on';
            logLine(sprintf('  %d 参数', length(names)));
        catch ME, logLine(['COMSOL失败: ' ME.message]); errordlg(ME.message, '错误'); end
    end

    function loadW()
        tf = S.edtTSP.Value;
        if isempty(tf) || ~isfile(tf), errordlg('TSP不存在', '错误'); return; end
        S.wavPath = tf; S.wavExe = S.edtWExe.Value;
        S.infoW = parseTSP4(tf);
        S.lblW.Text = sprintf('WavEDA: %d参数', length(S.infoW.params));
        logLine(['WavEDA: ' tf]);
        parentPanel = S.gridW.Parent;
        delete(S.gridW);
        S.gridW = uipanel(parentPanel, 'Position', [2 2 326 265], 'Title', '');
        if isempty(S.infoW.params)
            uilabel(S.gridW, 'Text', '无参数变量', 'Position', [5 130 316 20], 'FontColor', [0.5 0.5 0.5]);
            S.fieldsW = {};
        else
            inner = uipanel(S.gridW, 'Scrollable', 'on', 'Title', '');
            n = length(S.infoW.params); inner.Position = [0 0 326 max(260, n*28+5)];
            items = {'(无)'}; S.fieldsW = {};
            for i = 1:n
                nm = S.infoW.params(i).name;
                v = str2double(regexp(S.infoW.params(i).expression, '[\d.\-]+', 'match', 'once'));
                if isnan(v), v = 1; end
                y = n*28 - i*28;
                uilabel(inner, 'Text', nm, 'Position', [2 y+6 115 16], 'FontSize', 9);
                edt = uieditfield(inner, 'numeric', 'Position', [120 y+4 45 18], 'Value', v, 'FontSize', 10);
                S.fieldsW{i} = struct('name', nm, 'field', edt);
                items{end+1} = nm;
            end
            S.ddWSw.Items = items;
        end
        S.btnRunW.Enable = 'on'; S.btnSwW.Enable = 'on'; S.btnJoint.Enable = 'on';
        logLine(sprintf('  %d 参数', length(S.infoW.params)));
    end

    %% ========== TSP解析 ==========
    function info = parseTSP4(tspFile)
        info = struct(); info.params = struct('name', {}, 'expression', {});
        try
            tree = xmlread(tspFile); root = tree.getDocumentElement;
            vns = root.getElementsByTagName('var');
            for i = 1:vns.getLength
                v = vns.item(i-1);
                try info.params(end+1).name = char(v.getAttribute('name')); catch, continue; end
                try info.params(end).expression = char(v.getAttribute('expression')); catch, end
            end
        catch
            txt = fileread(tspFile);
            vm = regexp(txt, '<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"', 'tokens');
            for i = 1:length(vm)
                info.params(i) = struct('name', vm{i}{1}, 'expression', vm{i}{2});
            end
        end
    end

    %% ========== 仿真 ==========
    function applyC()
        if ~isfield(S, 'fieldsC'), return; end
        for i = 1:length(S.fieldsC)
            if ~isempty(S.fieldsC{i})
                try S.modelC.param.set(S.fieldsC{i}.name, num2str(S.fieldsC{i}.field.Value)); catch, end
            end
        end
    end

    function runC()
        if ~isfield(S, 'modelC'), return; end
        applyC(); S.lblStatus.Text = '⏳ COMSOL 仿真中...'; drawnow;
        logLine('COMSOL 开始仿真...');
        % 记录参数
        if isfield(S,'fieldsC')
            for i=1:length(S.fieldsC)
                if ~isempty(S.fieldsC{i})
                    logLine(sprintf('  参数 %s = %s', S.fieldsC{i}.name, num2str(S.fieldsC{i}.field.Value)));
                end
            end
        end
        logLine('COMSOL 仿真开始...');
        S.pb = uiprogressdlg(fig, 'Title', 'COMSOL', 'Message', '仿真中,请稍候...', 'Indeterminate', 'on');
        try
            t0 = tic; S.modelC.study('std1').run(); e = toc(t0);
            try close(S.pb); catch, end; S.lblStatus.Text = sprintf('COMSOL ✓ (%.0fs)', e);
            logLine(sprintf('COMSOL (%.1fs)', e));
            f = mphglobal(S.modelC, 'freq')/1e9; s11 = mphglobal(S.modelC, 'emw.S11dB');
            try s21 = mphglobal(S.modelC, 'emw.S21dB'); catch, s21 = []; end
            S.dC = struct('freq', f/1e9, 'S11', s11, 'S21', s21);
            cla(S.axC); plot(S.axC, S.dC.freq, S.dC.S11, 'b-', 'LineWidth', 1.5); hold(S.axC, 'on');
            if ~isempty(s21), plot(S.axC, S.dC.freq, s21, 'b--', 'LineWidth', 1); end; hold(S.axC, 'off');
            if S.chkRefC.Value, yline(S.axC, S.edtRefC.Value, 'k--', 'LineWidth', 0.5); end
            xlabel(S.axC, 'GHz'); grid(S.axC, 'on'); legend(S.axC, {'S11', 'S21'}, 'Location', 'best');
            title(S.axC, 'COMSOL');
            replotCompare();
        catch ME
            try close(S.pb); catch, end; logLine(['COMSOL ✗: ' ME.message]); errordlg(ME.message, '错误');
        end
    end

    function runW()
        if ~isfield(S, 'infoW'), return; end
        S.lblStatus.Text = '⏳ WavEDA 仿真中...'; drawnow;
        logLine('WavEDA 开始仿真...');
        if isfield(S,'fieldsW')
            for i=1:length(S.fieldsW)
                if ~isempty(S.fieldsW{i})
                    logLine(sprintf('  参数 %s = %s', S.fieldsW{i}.name, num2str(S.fieldsW{i}.field.Value)));
                end
            end
        end
        logLine('WavEDA 仿真开始...');
        portF = fullfile(S.workDir, 'cmp_p.txt');
        scr = fullfile(S.workDir, 'cmp_s.xml');
        fid = fopen(scr, 'w');
        fprintf(fid, '<?xml version="1.0"?>\n<script version="1.0">\n');
        fprintf(fid, '  <command cmdType="load" obj1="project" file="%s" />\n', S.wavPath);
        if isfield(S, 'fieldsW')
            for i = 1:length(S.fieldsW)
                if ~isempty(S.fieldsW{i})
                    fprintf(fid, '  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n', ...
                        S.fieldsW{i}.name, num2str(S.fieldsW{i}.field.Value));
                end
            end
        end
        fprintf(fid, '  <command cmdType="delete" obj1="mesh" />\n');
        fprintf(fid, '  <command cmdType="sim" solver="auto" />\n');
        fprintf(fid, '  <command cmdType="export" obj1="result" obj2="port" name="Port_S_data_1" file="%s" />\n', portF);
        fprintf(fid, '  <command cmdType="close" obj1="project" />\n');
        fprintf(fid, '  <command cmdType="close" obj1="gui" />\n');
        fprintf(fid, '</script>\n'); fclose(fid);
        lfs = dir(fullfile(fileparts(S.wavPath), '*.lock'));
        for i = 1:numel(lfs), try delete(fullfile(lfs(i).folder, lfs(i).name)); catch, end; end
        S.pb = uiprogressdlg(fig, 'Title', 'WavEDA', 'Message', '仿真中...', 'Indeterminate', 'on');
        try
            t0 = tic; system(sprintf('"%s" "script=%s"', S.wavExe, scr)); e = toc(t0);
            try delete(scr); catch, end; try close(S.pb); catch, end;
            S.lblStatus.Text = sprintf('WavEDA ✓ (%.0fs)', e);
            logLine(sprintf('WavEDA (%.1fs)', e));
            if isfile(portF)
                raw = load(portF); try delete(portF); catch, end
                S.dW = struct('freq', raw(:,1), 'S11', raw(:,2));
                if size(raw,2) >= 3, S.dW.S21 = raw(:,3); end
                cla(S.axW); plot(S.axW, S.dW.freq, S.dW.S11, '-', 'Color', [0.8 0.4 0], 'LineWidth', 1.5);
                hold(S.axW, 'on');
                if isfield(S.dW, 'S21'), plot(S.axW, S.dW.freq, S.dW.S21, '--', 'Color', [0.9 0.6 0], 'LineWidth', 1); end
                hold(S.axW, 'off');
                if S.chkRefW.Value, yline(S.axW, S.edtRefW.Value, 'k--', 'LineWidth', 0.5); end
                xlabel(S.axW, 'GHz'); grid(S.axW, 'on'); legend(S.axW, {'S11', 'S21'}, 'Location', 'best');
                title(S.axW, 'WavEDA');
                replotCompare();
            else, logLine('WavEDA: 无数据文件'); end
        catch ME
            try close(S.pb); catch, end; try delete(scr); catch, end
            logLine(['WavEDA ✗: ' ME.message]); errordlg(ME.message, '错误');
        end
    end

    function runJoint()
        runC(); runW();
    end

    function sweepC()
        if S.ddCSw.Value == "(无)", errordlg('请选参数', '提示'); return; end
        pn = S.ddCSw.Value; vs = linspace(S.edtCStart.Value, S.edtCEnd.Value, S.edtCN.Value);
        logLine(sprintf('COMSOL 扫参: %s (%d 点)', pn, length(vs)));
        cla(S.axC); hold(S.axC, 'on');
        for idx = 1:length(vs)
            v = vs(idx); S.modelC.param.set(pn, num2str(v));
            try S.modelC.sol('sol1').feature().remove('v1'); catch, end
            S.modelC.sol('sol1').createAutoSequence('std1'); try S.pb.Message=sprintf('%d/%d:%s',li,T,lbl); S.pb.Value=li/T; drawnow; catch, end
            try S.modelC.study('std1').run();
                f = mphglobal(S.modelC, 'freq')/1e9; s11 = mphglobal(S.modelC, 'emw.S11dB');
                plot(S.axC, f, s11, '-', 'LineWidth', 1);
            catch, end
        end
        hold(S.axC, 'off'); xlabel(S.axC, 'GHz'); grid(S.axC, 'on');
        title(S.axC, sprintf('COMSOL扫参: %s', pn));
        logLine(sprintf('COMSOL扫参完成: %s (%d点)', pn, length(vs)));
    end

    function sweepW()
        if S.ddWSw.Value == "(无)", errordlg('请选参数', '提示'); return; end
        swP={}; swV={};
        for si=1:2
            dd=eval(['S.ddWSw' iff(si>1,num2str(si),'')]);
            if dd.Value~="(无)"
                swP{end+1}=dd.Value;
                swV{end+1}=linspace(eval(['S.edtWStart' iff(si>1,num2str(si),'') '.Value']),...
                    eval(['S.edtWEnd' iff(si>1,num2str(si),'') '.Value']),...
                    eval(['S.edtWN' iff(si>1,num2str(si),'') '.Value']));
            end
        end
        if isfield(S,'extraWSw')
            for ri=1:length(S.extraWSw)
                if S.extraWSw{ri}.Value~="(无)"
                    swP{end+1}=S.extraWSw{ri}.Value;
                    swV{end+1}=linspace(S.extraWStart{ri}.Value,S.extraWEnd{ri}.Value,S.extraWN{ri}.Value);
                end
            end
        end
        if isempty(swP), errordlg('至少选一个参数','提示'); return; end
        T=prod(cellfun(@length,swV));
        logLine(sprintf('WavEDA扫参: %s (%d组合)',strjoin(swP,'×'),T));
        [grids{1:length(swV)}]=ndgrid(swV{:});
        cla(S.axW); hold(S.axW,'on'); colors=lines(min(T,30)); legends={}; li=1;
        S.pb=uiprogressdlg(fig,'Title','WavEDA扫参','Message',sprintf('0/%d',T),'Value',0);
        for idx=1:T
            lbl='';
            for di=1:length(swP)
                v=grids{di}(idx); pn=swP{di};
                lbl=[lbl sprintf('%s%s=%.3g',iff(di>1,', ',''),pn,v)];
            end
            try S.pb.Message=sprintf('%d/%d: %s',idx,T,lbl); S.pb.Value=idx/T; drawnow; catch, end
            try
                pF = fullfile(S.workDir, sprintf('ws_p%d.txt', idx));
                scr = fullfile(S.workDir, 'ws_s.xml');
                fid = fopen(scr, 'w');
                fprintf(fid, '<?xml version="1.0"?>\n<script version="1.0">\n');
                fprintf(fid, '  <command cmdType="load" obj1="project" file="%s" />\n', S.wavPath);
                for di=1:length(swP), fprintf(fid, '  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n', swP{di}, num2str(grids{di}(idx))); end
                fprintf(fid, '  <command cmdType="delete" obj1="mesh" />\n');
                fprintf(fid, '  <command cmdType="sim" solver="auto" />\n');
                fprintf(fid, '  <command cmdType="export" obj1="result" obj2="port" name="Port_S_data_1" file="%s" />\n', pF);
                fprintf(fid, '  <command cmdType="close" obj1="project" />\n');
                fprintf(fid, '  <command cmdType="close" obj1="gui" />\n');
                fprintf(fid, '</script>\n'); fclose(fid);
                system(sprintf('"%s" "script=%s"', S.wavExe, scr));
                if isfile(pF), raw = load(pF); plot(S.axW, raw(:,1), raw(:,2), '-', 'Color', colors(li,:), 'LineWidth', 1);
                    legends{li}=lbl; li=li+1; try delete(pF); catch, end; end
                try delete(scr); catch, end
            catch ME, logLine(['跳过:' ME.message]); end
        end
        try close(S.pb); catch, end; S.pb=[];
        hold(S.axW, 'off'); xlabel(S.axW, 'GHz'); grid(S.axW, 'on');
        if~isempty(legends), legend(S.axW, legends, 'Location', 'bestoutside', 'FontSize', 6); end
        title(S.axW, sprintf('WavEDA扫参:%s', strjoin(swP, ' × ')));
        logLine(sprintf('WavEDA扫参完成:%d/%d', li-1, T));
    end

    function replotCompare()
        if ~isfield(S, 'dC') || ~isfield(S, 'dW'), return; end
        cla(S.axV); hold(S.axV, 'on'); legends = {};
        if S.chkVS11.Value
            plot(S.axV, S.dC.freq, S.dC.S11, 'b-', 'LineWidth', 1.5); legends{end+1} = 'C-S11';
            plot(S.axV, S.dW.freq, S.dW.S11, '-', 'Color', [0.8 0.4 0], 'LineWidth', 1.2); legends{end+1} = 'W-S11';
        end
        if S.chkVS21.Value && isfield(S.dC, 'S21') && ~isempty(S.dC.S21) ...
                && isfield(S.dW, 'S21') && ~isempty(S.dW.S21)
            plot(S.axV, S.dC.freq, S.dC.S21, 'b--', 'LineWidth', 1); legends{end+1} = 'C-S21';
            plot(S.axV, S.dW.freq, S.dW.S21, '--', 'Color', [0.9 0.6 0], 'LineWidth', 1); legends{end+1} = 'W-S21';
        end
        if S.chkDeltaV.Value
            w_int = interp1(S.dW.freq, S.dW.S11, S.dC.freq, 'linear');
            plot(S.axV, S.dC.freq, S.dC.S11 - w_int, 'r:', 'LineWidth', 1); legends{end+1} = 'ΔS11';
        end
        hold(S.axV, 'off'); xlabel(S.axV, 'GHz'); ylabel(S.axV, 'dB'); grid(S.axV, 'on');
        legend(S.axV, legends, 'Location', 'best', 'FontSize', 8); title(S.axV, 'COMSOL vs WavEDA');
        [~, iC] = min(S.dC.S11); [~, iW] = min(S.dW.S11);
        S.tblDelta.Data = {
            'f0(GHz)', sprintf('%.3f', S.dC.freq(iC)), sprintf('%.3f', S.dW.freq(iW)), sprintf('%.1fM', abs(S.dC.freq(iC)-S.dW.freq(iW))*1000)
            'S11min', sprintf('%.2f', min(S.dC.S11)), sprintf('%.2f', min(S.dW.S11)), sprintf('%.2f', abs(min(S.dC.S11)-min(S.dW.S11)))
            };
    end
    function r=iff(cond,a,b), if cond,r=a;else,r=b;end,end
    function s=merge(pre,val,cond), if cond, s=[pre val]; else, s=''; end, end
    function addExtraC()
        S.extraCRows=S.extraCRows+1; r=S.extraCRows; y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraC,'Position',[2 y 60 16],'Items',S.ddCSw.Items,'Value','(无)','FontSize',7);
        st=uieditfield(S.pnlExtraC,'numeric','Position',[64 y 24 16],'Value',1);
        en=uieditfield(S.pnlExtraC,'numeric','Position',[90 y 24 16],'Value',10);
        nn=uieditfield(S.pnlExtraC,'numeric','Position',[116 y 16 14],'Value',2);
        S.extraCSw{r}=dd; S.extraCStart{r}=st; S.extraCEnd{r}=en; S.extraCN{r}=nn;
    end
    function addExtraC()
        S.extraCRows=S.extraCRows+1; r=S.extraCRows; y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraC,'Position',[2 y 60 16],'Items',S.ddCSw.Items,'Value','(无)','FontSize',7);
        st=uieditfield(S.pnlExtraC,'numeric','Position',[64 y 24 16],'Value',1);
        en=uieditfield(S.pnlExtraC,'numeric','Position',[90 y 24 16],'Value',10);
        nn=uieditfield(S.pnlExtraC,'numeric','Position',[116 y 16 14],'Value',2);
        S.extraCSw{r}=dd; S.extraCStart{r}=st; S.extraCEnd{r}=en; S.extraCN{r}=nn;
    end
    function addExtraW()
        S.extraWRows=S.extraWRows+1; r=S.extraWRows; y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraW,'Position',[2 y 60 16],'Items',S.ddWSw.Items,'Value','(无)','FontSize',7);
        st=uieditfield(S.pnlExtraW,'numeric','Position',[64 y 24 16],'Value',1);
        en=uieditfield(S.pnlExtraW,'numeric','Position',[90 y 24 16],'Value',10);
        nn=uieditfield(S.pnlExtraW,'numeric','Position',[116 y 16 14],'Value',2);
        S.extraWSw{r}=dd; S.extraWStart{r}=st; S.extraWEnd{r}=en; S.extraWN{r}=nn;
    end
end
