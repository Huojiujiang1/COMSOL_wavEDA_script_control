function waveda_gui_standalone()
%% waveda_gui_standalone — WavEDA 通用自动化 GUI (单文件版)
%  合并了 waveda_gui + waveda_tsp + waveda_xml + waveda_run
%  无需任何其他 .m 文件依赖, 独立运行

    S = struct(); S.paramFields = {}; S.progBar = [];
    S.sweepResults = {}; S.extraRows = 0;
    S.workDir = fileparts(mfilename('fullpath'));
    if isempty(S.workDir), S.workDir = pwd; end
    S.wavExe = 'L:\ruanjian\waveda\WavEDA.exe';
    S.devices = scanDevices(S.workDir);

    fig = uifigure('Name', 'WavEDA 通用 GUI (单文件版)', ...
        'Position', [20 20 1280 820], 'Resize', 'on');

    %% ===== 顶部: 器件选择 =====
    uipanel(fig, 'Title', '器件选择', 'Position', [5 760 1270 55], 'FontSize',12,'FontWeight','bold');
    uilabel(fig, 'Text', '器件:', 'Position', [10 777 40 22]);
    devNames = [cellfun(@(d)d.name,S.devices,'UniformOutput',false), {'📁 浏览外部TSP...'}];
    S.ddDevice = uidropdown(fig, 'Position', [50 775 200 22], 'Items', devNames, 'Value', devNames{1});
    S.btnLoad = uibutton(fig, 'push', 'Text', '📂 加载', ...
        'Position', [255 773 60 26], 'FontWeight','bold', 'ButtonPushedFcn', @(~,~)loadSelected());
    S.lblVarCount = uilabel(fig, 'Text', '选器件后点加载', 'Position', [320 777 180 22], 'FontColor',[0.5 0.5 0.5]);
    uilabel(fig, 'Text', 'WavEDA:', 'Position', [510 777 55 22]);
    S.edtExe = uieditfield(fig,'text','Position',[565 775 450 22], 'Value', S.wavExe);

    %% ===== 左: 参数 =====
    pnlParam = uipanel(fig, 'Title', '模型参数', 'Position',[5 265 330 490], 'FontSize',11,'FontWeight','bold');
    S.paramGrid = uipanel(pnlParam, 'Position',[2 2 326 464], 'Title','');
    uilabel(S.paramGrid, 'Text', '选择器件后点击"📂 加载"', 'Position',[10 220 306 20], ...
        'FontColor',[0.5 0.5 0.5], 'HorizontalAlignment','center');

    %% ===== 右: 绘图 =====
    pnlPlot = uipanel(fig, 'Title', '结果', 'Position',[340 340 935 415], 'FontSize',11,'FontWeight','bold');
    S.ax = uiaxes(pnlPlot, 'Position', [10 5 775 385]);
    xlabel(S.ax,'频率(GHz)/时间(ns)'); ylabel(S.ax,'值'); grid(S.ax,'on'); hold(S.ax,'on');
    title(S.ax, '选择器件 → 加载 → 仿真');

    uilabel(pnlPlot,'Text','类型:','Position',[795 360 40 18],'FontSize',9);
    S.ddDataType = uidropdown(pnlPlot,'Position',[795 340 130 22], ...
        'Items',{'S参数(port)','时域(obv)'},'Value','S参数(port)');
    uilabel(pnlPlot,'Text','曲线:','Position',[795 312 40 18],'FontSize',9);
    S.lstExpr = uilistbox(pnlPlot,'Position',[795 155 130 150], ...
        'Items',{'S11_dB'},'FontSize',9,'Multiselect','on');
    uibutton(pnlPlot,'push','Text','+S11','Position',[795 130 40 22],'FontSize',8, ...
        'ButtonPushedFcn',@(~,~)toggleExpr('S11_dB'));
    uibutton(pnlPlot,'push','Text','+S21','Position',[838 130 40 22],'FontSize',8, ...
        'ButtonPushedFcn',@(~,~)toggleExpr('S21_dB'));
    uibutton(pnlPlot,'push','Text','+VSWR','Position',[881 130 45 22],'FontSize',8, ...
        'ButtonPushedFcn',@(~,~)toggleExpr('VSWR'));
    uilabel(pnlPlot,'Text','参考线:','Position',[795 82 50 16],'FontSize',9);
    S.edtRef = uieditfield(pnlPlot,'numeric','Position',[845 80 45 18],'Value',-10);
    S.chkRef = uicheckbox(pnlPlot,'Text','显示','Position',[895 80 45 18],'Value',1);
    uibutton(pnlPlot,'push','Text','🔄 重绘','Position',[795 55 62 22],'FontSize',9, ...
        'ButtonPushedFcn',@(~,~)replot());
    uibutton(pnlPlot,'push','Text','📈 导出','Position',[860 55 68 22],'FontSize',9, ...
        'ButtonPushedFcn',@(~,~)exportPlot());

    %% ===== 按钮条 =====
    uipanel(fig,'Title','','Position',[5 230 1270 32],'BorderType','none');
    S.btnSingle = uibutton(fig,'push','Text','▶ 仿真', ...
        'Position',[10 231 90 30],'FontWeight','bold','Enable','off', ...
        'BackgroundColor',[0.25 0.65 0.25],'FontColor',[1 1 1],'ButtonPushedFcn',@(~,~)runSingle());
    S.btnSweep = uibutton(fig,'push','Text','🔄 扫参', ...
        'Position',[105 231 80 30],'FontWeight','bold','Enable','off', ...
        'BackgroundColor',[0.2 0.5 0.8],'FontColor',[1 1 1],'ButtonPushedFcn',@(~,~)runSweep());
    S.btnExport = uibutton(fig,'push','Text','📊 CSV', ...
        'Position',[190 231 70 30],'Enable','off','ButtonPushedFcn',@(~,~)exportResults());
    S.btnClear  = uibutton(fig,'push','Text','清图','Position',[265 231 50 30],'ButtonPushedFcn',@(~,~)clearPlot());
    S.lblStatus = uilabel(fig,'Text','就绪','Position',[325 235 335 18],'FontSize',10);

    %% ===== 左下: 扫描 =====
    pnlSweep = uipanel(fig,'Title','参数扫描','Position',[5 5 340 220],'FontSize',11,'FontWeight','bold');
    S.ddSwLabel = uilabel(pnlSweep,'Text','(加载后填充)','Position',[5 195 320 16],'FontSize',8,'FontColor',[0.5 0.5 0.5]);
    uilabel(pnlSweep,'Text','P1:','Position',[5 170 25 22]);
    S.ddSw(1)=uidropdown(pnlSweep,'Position',[30 170 100 22],'Items',{'(无)'},'Value','(无)');
    uilabel(pnlSweep,'Text','起','Position',[133 170 18 22]);
    S.edtStart(1)=uieditfield(pnlSweep,'numeric','Position',[152 170 50 22],'Value',1);
    uilabel(pnlSweep,'Text','止','Position',[204 170 18 22]);
    S.edtEnd(1)=uieditfield(pnlSweep,'numeric','Position',[223 170 50 22],'Value',10);
    uilabel(pnlSweep,'Text','步','Position',[275 170 18 22]);
    S.edtN(1)=uieditfield(pnlSweep,'numeric','Position',[294 170 30 22],'Value',3);
    uilabel(pnlSweep,'Text','P2:','Position',[5 142 25 22]);
    S.ddSw(2)=uidropdown(pnlSweep,'Position',[30 142 100 22],'Items',{'(无)'},'Value','(无)');
    uilabel(pnlSweep,'Text','起','Position',[133 142 18 22]);
    S.edtStart(2)=uieditfield(pnlSweep,'numeric','Position',[152 142 50 22],'Value',1);
    uilabel(pnlSweep,'Text','止','Position',[204 142 18 22]);
    S.edtEnd(2)=uieditfield(pnlSweep,'numeric','Position',[223 142 50 22],'Value',10);
    uilabel(pnlSweep,'Text','步','Position',[275 142 18 22]);
    S.edtN(2)=uieditfield(pnlSweep,'numeric','Position',[294 142 30 22],'Value',3);
    S.pnlExtra=uipanel(pnlSweep,'Position',[2 5 326 110],'BorderType','none');
    uibutton(pnlSweep,'push','Text','+','Position',[5 115 22 20],'FontWeight','bold','ButtonPushedFcn',@(~,~)addParamRow());

    %% ===== 右下: 日志 =====
    tblLog=uipanel(fig,'Title','','Position',[350 5 915 220],'BorderType','none');
    S.logArea=uitextarea(tblLog,'Position',[2 2 480 215],'Editable','off','FontSize',9);
    S.tblResults=uitable(tblLog,'Position',[488 2 425 215], ...
        'ColumnName',{'参数组合','结果'},'ColumnWidth',{120,280},'FontSize',9);
    logLine('=== WavEDA 通用 GUI (单文件版) ===');
    logLine(sprintf('发现 %d 器件',length(S.devices)));
    for i=1:length(S.devices)
        logLine(sprintf('  [%d] %s (%d参数)',i,S.devices{i}.name,S.devices{i}.nVars));
    end

    %% ===============================================================
    %  内部函数: TSP 解析 (原 waveda_tsp.m)
    %% ===============================================================
    function info = parseTSP(tspFile)
        info = struct(); info.params=struct('name',{},'expression',{}); info.freq=struct('start',{},'end',{},'step',{},'points',{});
        info.ports=struct('name',{},'impedance',{}); info.materials=struct('name',{},'epsilon_r',{});
        try
            tree = xmlread(tspFile); root = tree.getDocumentElement;
            vns = root.getElementsByTagName('var');
            for i=1:vns.getLength
                v=vns.item(i-1);
                try info.params(end+1).name=char(v.getAttribute('name')); catch, continue; end
                try info.params(end).expression=char(v.getAttribute('expression')); catch, end
            end
            pns=root.getElementsByTagName('frequency-pulse');
            for i=1:pns.getLength
                p=pns.item(i-1);
                try
                    if contains(char(p.getAttribute('type')),'freq')&&contains(char(p.getAttribute('physics-type')),'EM')
                        info.freq(end+1)=struct('start',str2double(p.getAttribute('start')),...
                            'end',str2double(p.getAttribute('end')),'step',str2double(p.getAttribute('step')),...
                            'points',str2double(p.getAttribute('point')));
                    end
                catch, end
            end
            ptns=root.getElementsByTagName('lumped-port');
            for i=1:ptns.getLength
                pt=ptns.item(i-1);
                try info.ports(end+1).name=char(pt.getAttribute('name')); catch, info.ports(end+1).name='1'; end
                try info.ports(end).impedance=char(pt.getAttribute('resistance')); catch, info.ports(end).impedance='50'; end
            end
            mns=root.getElementsByTagName('material');
            for i=1:mns.getLength
                m=mns.item(i-1); mm=struct(); mm.epsilon_r=1;
                try mm.name=char(m.getAttribute('name')); catch, continue; end
                try
                    em=m.getElementsByTagName('em-material').item(0);
                    r=char(em.getAttribute('EM-regular')); vv=sscanf(r,'%f,'); if~isempty(vv), mm.epsilon_r=vv(1); end
                catch, end
                info.materials(end+1)=mm;
            end
        catch
            % xmlread 失败, 正则回退
            txt=fileread(tspFile);
            vm=regexp(txt,'<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"','tokens');
            for i=1:length(vm)
                info.params(i)=struct('name',vm{i}{1},'expression',vm{i}{2});
            end
            pm=regexp(txt,'<frequency-pulse([^>]*)/>','tokens');
            for i=1:length(pm)
                a=pm{i}{1};
                if contains(a,'freq-domain')&&contains(a,'physics-type="EM"')
                    s=regexp(a,'start="([^"]*)"','tokens','once'); e=regexp(a,'end="([^"]*)"','tokens','once');
                    t=regexp(a,'step="([^"]*)"','tokens','once'); pn=regexp(a,'point="([^"]*)"','tokens','once');
                    if~isempty(s)&&~isempty(e)
                        info.freq(end+1)=struct('start',str2double(s{1}),'end',str2double(e{1}),...
                            'step',str2double(t{1}),'points',str2double(pn{1}));
                    end
                end
            end
            ptm=regexp(txt,'<lumped-port[^>]*name="([^"]*)"[^>]*resistance="([^"]*)"','tokens');
            for i=1:length(ptm)
                info.ports(i)=struct('name',ptm{i}{1},'impedance',ptm{i}{2});
            end
        end
    end

    %% ===============================================================
    %  内部函数: 仿真运行 + 数据读取 (原 waveda_run.m)
    %% ===============================================================
    function status = runWavEDA(scriptFile)
        exe=S.edtExe.Value; if~isfile(exe), exe=S.wavExe; end
        cmd=sprintf('"%s" "script=%s"',exe,scriptFile);
        [status,~]=system(cmd);
    end
    function data = readPort(file)
        raw=load(file); data=struct(); data.freq=raw(:,1); data.S11_dB=raw(:,2);
        if size(raw,2)>=3, data.S21_dB=raw(:,3); end
        if size(raw,2)>=4, data.S12_dB=raw(:,4); end
        if size(raw,2)>=5, data.S22_dB=raw(:,5); end
    end
    function data = readObv(file)
        raw=load(file); data=struct(); data.time=raw(:,1); data.trace_1=raw(:,2);
        if size(raw,2)>=3, data.trace_2=raw(:,3); end
    end

    %% ===============================================================
    %% ======== GUI 回调 ========
    function logLine(msg)
        S.logArea.Value=[S.logArea.Value;['[' char(datetime('now','Format','HH:mm:ss')) '] ' msg]]; drawnow;
    end
    function devices=scanDevices(baseDir)
        devices={}; dirs=dir(baseDir);
        for i=1:length(dirs)
            if~dirs(i).isdir||startsWith(dirs(i).name,'.'), continue; end
            tf=fullfile(baseDir,dirs(i).name,[dirs(i).name '.tsp']);
            if isfile(tf)
                try txt=fileread(tf); nV=length(strfind(txt,'<var ')); catch, nV=0; end
                devices{end+1}=struct('name',dirs(i).name,'path',tf,'nVars',nV);
            end
        end
    end
    function loadSelected()
        sel=S.ddDevice.Value;
        if strcmp(sel,'📁 浏览外部TSP...')
            [f,p]=uigetfile('*.tsp'); if isequal(f,0), return; end
            fp=fullfile(p,f); [~,nm]=fileparts(f);
            try txt=fileread(fp); nV=length(strfind(txt,'<var ')); catch, nV=0; end
            loadDevice(struct('name',['[外部]' nm],'path',fp,'nVars',nV)); return;
        end
        idx=find(strcmp(S.ddDevice.Items,sel));
        if isempty(idx)||idx>length(S.devices), return; end
        loadDevice(S.devices{idx});
    end
    function loadDevice(d)
        S.currentDevice=d; info=parseTSP(d.path);
        delete(S.paramGrid); S.paramGrid=uipanel(pnlParam,'Position',[2 2 326 464],'Title','');
        S.paramFields={};
        if isempty(info.params)
            uilabel(S.paramGrid,'Text','此工程无参数变量','Position',[10 220 306 20],'FontColor',[0.7 0.5 0.3]);
            S.lblVarCount.Text='无参数'; S.btnSingle.Enable='on'; S.btnSweep.Enable='off';
            S.ddSw(1).Items={'(无)'}; S.ddSw(2).Items={'(无)'};
            logLine(['加载:' d.name ' (无参数)']);
        else
            inner=uipanel(S.paramGrid,'Scrollable','on','Title','');
            n=length(info.params); inner.Position=[0 0 330 min(470,n*32+10)]; yTop=n*32; paramItems={'(无)'};
            for i=1:n
                nm=info.params(i).name;
                v=str2double(regexp(info.params(i).expression,'[\d.\-]+','match','once'));
                if isnan(v), v=1; end
                y=yTop-i*32;
                uilabel(inner,'Text',nm,'Position',[3 y+8 115 16],'FontSize',9);
                edt=uieditfield(inner,'numeric','Position',[120 y+4 55 20],'Value',v,'FontSize',10);
                S.paramFields{i}=struct('name',nm,'field',edt);
                paramItems{end+1}=nm;
            end
            S.ddSw(1).Items=paramItems; S.ddSw(2).Items=paramItems;
            S.ddSwLabel.Text=sprintf('%d参数',n); S.ddSwLabel.FontColor=[0.2 0.5 0.2];
            S.lblVarCount.Text=sprintf('%d参数',n); S.lblVarCount.FontColor=[0.2 0.6 0.2];
            S.btnSingle.Enable='on'; S.btnSweep.Enable='on';
            logLine(sprintf('加载:%s (%d参数)',d.name,n));
        end
        title(S.ax,sprintf('%s — 已加载',d.name));
        if length(info.ports)>=2, S.lstExpr.Items={'S11_dB','S21_dB','S12_dB','S22_dB','VSWR'};
        else, S.lstExpr.Items={'S11_dB'}; end
    end
    function p=collectParams()
        p=struct('name',{},'value',{});
        for i=1:length(S.paramFields)
            if isvalid(S.paramFields{i}.field)
                p(i).name=S.paramFields{i}.name;
                p(i).value=num2str(S.paramFields{i}.field.Value);
            end
        end
    end
    function f=genScript(params,portF,obvF)
        f=fullfile(S.workDir,sprintf('temp_%s.xml',char(datetime('now','Format','HHmmss'))));
        fid=fopen(f,'w');
        fprintf(fid,'<?xml version="1.0"?>\n<script version="1.0">\n');
        fprintf(fid,'  <command cmdType="load" obj1="project" file="%s" />\n',S.currentDevice.path);
        for i=1:length(params)
            fprintf(fid,'  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n',params(i).name,params(i).value);
        end
        fprintf(fid,'  <command cmdType="delete" obj1="mesh" />\n');
        fprintf(fid,'  <command cmdType="sim" solver="auto" />\n');
        if~isempty(portF), fprintf(fid,'  <command cmdType="export" obj1="result" obj2="port" name="Port_S_data_1" file="%s" />\n',portF); end
        if~isempty(obvF),  fprintf(fid,'  <command cmdType="export" obj1="result" obj2="obv" name="E_data_1" file="%s" />\n',obvF); end
        fprintf(fid,'  <command cmdType="close" obj1="project" />\n');
        fprintf(fid,'  <command cmdType="close" obj1="gui" />\n');
        fprintf(fid,'</script>\n'); fclose(fid);
    end
    function toggleExpr(ename)
        items=S.lstExpr.Items;
        if any(strcmp(items,ename)), items(strcmp(items,ename))=[]; else, items{end+1}=ename; end
        S.lstExpr.Items=items; if~isempty(items), S.lstExpr.Value=items(end); end
    end
    function runSingle()
        if~isfield(S,'currentDevice'), errordlg('请先加载器件','提示'); return; end
        S.btnSingle.Enable='off'; S.lblStatus.Text='⏳ 仿真中...'; S.lblStatus.FontColor=[0.8 0.5 0]; drawnow;
        params=collectParams(); portF=fullfile(S.workDir,'port_data.txt'); obvF=fullfile(S.workDir,'obv_data.txt');
        f=genScript(params,portF,obvF);
        lfs=dir(fullfile(fileparts(S.currentDevice.path),'*.lock'));
        for li=1:numel(lfs), try delete(fullfile(lfs(li).folder,lfs(li).name)); catch, end; end
        logLine('仿真...');
        S.progBar=uiprogressdlg(fig,'Title','WavEDA','Message','仿真中...','Indeterminate','on');
        try
            t0=tic; runWavEDA(f); e=toc(t0); try delete(f); catch, end
            try close(S.progBar); catch, end; S.progBar=[];
            S.lblStatus.Text=sprintf('✓ (%.0fs)',e); S.lblStatus.FontColor=[0.2 0.6 0.2];
            logLine(sprintf('完成(%.1fs)',e)); plotResult();
        catch ME
            try close(S.progBar); catch, end; S.progBar=[]; try delete(f); catch, end
            S.lblStatus.Text='✗ 失败'; S.lblStatus.FontColor=[0.8 0.2 0.2];
            logLine(['失败:' ME.message]); errordlg(ME.message,'错误');
        end
        S.btnSingle.Enable='on';
    end
    function plotResult()
        isPort=contains(S.ddDataType.Value,'S参数');
        dataFile=fullfile(S.workDir,'port_data.txt'); if~isPort, dataFile=fullfile(S.workDir,'obv_data.txt'); end
        if~isfile(dataFile)
            logLine(['数据文件不存在: ' dataFile ' — TSP需预配置Port_S_data_1/E_data_1导出节点']);
            title(S.ax,'数据文件不存在 — TSP需预配导出节点'); return;
        end
        if isPort, data=readPort(dataFile); S.cached=data; S.cachedPort=true;
        else, data=readObv(dataFile); S.cached=data; S.cachedPort=false; end
        sel=S.lstExpr.Value; if isempty(sel), sel=S.lstExpr.Items(1); end
        if ischar(sel), sel={sel}; end
        cla(S.ax); hold(S.ax,'on'); colors=lines(length(sel)); legends={};
        for i=1:length(sel)
            try
                if isPort
                    xD=data.freq; xL='频率(GHz)';
                    switch sel{i}
                        case 'S11_dB', yD=data.S11_dB;
                        case 'S21_dB', if isfield(data,'S21_dB'), yD=data.S21_dB; else, continue; end
                        case 'S12_dB', if isfield(data,'S12_dB'), yD=data.S12_dB; else, continue; end
                        case 'S22_dB', if isfield(data,'S22_dB'), yD=data.S22_dB; else, continue; end
                        case 'VSWR', sl=10.^(data.S11_dB/20); yD=(1+abs(sl))./(1-abs(sl));
                        otherwise, continue;
                    end
                else
                    xD=data.time; xL='时间(ns)';
                    switch sel{i}
                        case 'trace_1', yD=data.trace_1;
                        case 'trace_2', if isfield(data,'trace_2'), yD=data.trace_2; else, continue; end
                        otherwise, yD=data.trace_1;
                    end
                end
                plot(S.ax,xD,yD,'-','Color',colors(i,:),'LineWidth',1.5); legends{end+1}=sel{i};
            catch ME, logLine([char(sel{i}) ':' ME.message]); end
        end
        hold(S.ax,'off');
        if S.chkRef.Value&&isPort, yline(S.ax,S.edtRef.Value,'k--','LineWidth',0.5); end
        xlabel(S.ax,xL); grid(S.ax,'on');
        if~isempty(legends), legend(S.ax,legends,'Location','best','FontSize',9); end
        title(S.ax,sprintf('%s — %s',S.currentDevice.name,S.ddDataType.Value));
    end
    function replot()
        if isempty(S.cached), return; end
        cla(S.ax); hold(S.ax,'on');
        sel=S.lstExpr.Value; if isempty(sel), sel=S.lstExpr.Items(1); end
        if ischar(sel), sel={sel}; end
        colors=lines(length(sel)); legends={};
        for i=1:length(sel)
            try
                if S.cachedPort
                    xD=S.cached.freq;
                    switch sel{i}
                        case 'S11_dB', yD=S.cached.S11_dB;
                        case 'S21_dB', if isfield(S.cached,'S21_dB'), yD=S.cached.S21_dB; else, continue; end
                        case 'VSWR', sl=10.^(S.cached.S11_dB/20); yD=(1+abs(sl))./(1-abs(sl));
                        otherwise, continue;
                    end
                else
                    xD=S.cached.time;
                    yD=S.cached.trace_1;
                end
                plot(S.ax,xD,yD,'-','Color',colors(i,:),'LineWidth',1.5); legends{end+1}=sel{i};
            catch, end
        end
        hold(S.ax,'off'); grid(S.ax,'on');
        if S.chkRef.Value&&S.cachedPort, yline(S.ax,S.edtRef.Value,'k--','LineWidth',0.5); end
    end
    function clearPlot(), cla(S.ax); title(S.ax,''); grid(S.ax,'on'); end
    function addParamRow()
        S.extraRows=S.extraRows+1; r=S.extraRows; y=92-(r-1)*22;
        dd=uidropdown(S.pnlExtra,'Position',[2 y 100 20],'Items',S.ddSw(1).Items,'Value','(无)');
        uieditfield(S.pnlExtra,'numeric','Position',[105 y+1 42 18],'Value',1);
        uieditfield(S.pnlExtra,'numeric','Position',[150 y+1 42 18],'Value',10);
        uieditfield(S.pnlExtra,'numeric','Position',[195 y+1 28 18],'Value',3);
    end
    function runSweep()
        if~isfield(S,'currentDevice')||isempty(S.paramFields), errordlg('请先加载有参数器件','提示'); return; end
        swP={}; swV={};
        for si=1:2
            pn=S.ddSw(si).Value; if~strcmp(pn,'(无)'), swP{end+1}=pn; swV{end+1}=linspace(S.edtStart(si).Value,S.edtEnd(si).Value,S.edtN(si).Value); end
        end
        if isempty(swP), errordlg('至少选一个参数','错误'); return; end
        T=prod(cellfun(@length,swV)); logLine(sprintf('扫描:%s,%d组合',strjoin(swP,'×'),T));
        [grids{1:length(swV)}]=ndgrid(swV{:}); R={}; c=0;
        S.progBar=uiprogressdlg(fig,'Title','扫描','Message',sprintf('0/%d',T),'Value',0);
        cla(S.ax); hold(S.ax,'on'); colors=lines(min(T,50)); L={}; li=1;
        isPort=contains(S.ddDataType.Value,'S参数');
        for idx=1:T
            c=c+1; lp={}; pC=collectParams();
            for di=1:length(swP)
                v=grids{di}(idx); pn=swP{di};
                for j=1:length(pC), if strcmpi(pC(j).name,pn), pC(j).value=num2str(v); break; end; end
                lp{end+1}=sprintf('%s=%.3g',pn,v);
            end
            lbl=strjoin(lp,',');
            try S.progBar.Message=sprintf('%d/%d:%s',c,T,lbl); S.progBar.Value=c/T; drawnow; catch, end
            try
                tspDir=fileparts(S.currentDevice.path);
                lfs=dir(fullfile(tspDir,'*.lock')); for lj=1:numel(lfs), try delete(fullfile(lfs(lj).folder,lfs(lj).name)); catch, end; end
                pF=fullfile(S.workDir,sprintf('port_%d.txt',c)); oF=fullfile(S.workDir,sprintf('obv_%d.txt',c));
                f=genScript(pC,pF,oF); runWavEDA(f); try delete(f); catch, end
                if isPort, d=readPort(pF); Y=d.S11_dB; X=d.freq; xL='频率(GHz)';
                else, d=readObv(oF); Y=d.trace_1; X=d.time; xL='时间(ns)'; end
                try delete(pF); catch, end; try delete(oF); catch, end
                L{li}=lbl; R{li,1}=lbl; R{li,2}=sprintf('min=%.2f',min(Y));
                plot(S.ax,X,Y,'Color',colors(mod(li-1,size(colors,1))+1,:),'LineWidth',1); li=li+1;
            catch ME, fprintf(2,'[WARN] %s: %s\n',lbl,ME.message); end
        end
        hold(S.ax,'off'); if S.chkRef.Value, yline(S.ax,S.edtRef.Value,'k--','LineWidth',0.5); end
        xlabel(S.ax,xL); grid(S.ax,'on');
        if~isempty(L), legend(S.ax,L,'Location','bestoutside','FontSize',6); end
        title(S.ax,sprintf('%s:%s',S.currentDevice.name,strjoin(swP,' × ')));
        try close(S.progBar); catch, end; S.progBar=[];
        S.lblStatus.Text=sprintf('完成%d/%d',li-1,T); logLine(sprintf('扫描:%d/%d',li-1,T));
        S.sweepResults=R; if~isempty(R), S.tblResults.Data=R(1:min(end,50),:); end
        S.btnExport.Enable='on';
    end
    function exportResults()
        if isempty(S.sweepResults), errordlg('无结果','提示'); return; end
        [f,p]=uiputfile('*.csv','导出'); if isequal(f,0), return; end
        T=cell2table(S.sweepResults,'VariableNames',{'参数','结果'}); writetable(T,fullfile(p,f));
        msgbox(['已导出:' fullfile(p,f)],'成功');
    end
    function exportPlot()
        Ls=findobj(S.ax,'Type','Line'); if isempty(Ls), errordlg('无曲线','提示'); return; end
        [f,p]=uiputfile('*.csv','导出'); if isequal(f,0), return; end; T=table();
        for i=1:length(Ls)
            xd=get(Ls(i),'XData'); yd=get(Ls(i),'YData');
            if isempty(xd)||length(xd)<2, continue; end
            Tn=table(xd(:),yd(:),'VariableNames',{sprintf('X_%d',i),sprintf('Y_%d',i)}); T=[T,Tn];
        end
        writetable(T,fullfile(p,f)); msgbox(['已导出:' fullfile(p,f)],'成功');
    end
end
