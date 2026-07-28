function comparison_gui_final()
%% comparison_gui v5 — 完全修复版
%  修复: 日志/清日志/扫参进度条/锁文件/曲线标签
    S=struct();S.workDir=fileparts(mfilename('fullpath'));if isempty(S.workDir),S.workDir=pwd;end
    fig=uifigure('Name','COMSOL vs WavEDA v5','Position',[5 5 1360 860],'Resize','on');

    %% 顶部加载
    uipanel(fig,'Title','工程加载','Position',[5 780 1350 75],'FontSize',12,'FontWeight','bold');
    uilabel(fig,'Text','COMSOL:','Position',[15 815 60 22],'FontColor',[0.2 0.5 0.8],'FontWeight','bold');
    S.edtC=uieditfield(fig,'text','Position',[80 815 450 22],'Value','');
    uibutton(fig,'push','Text','浏览','Position',[535 813 45 26],'ButtonPushedFcn',@(~,~)browseF(S.edtC,'*.mph'));
    S.btnC=uibutton(fig,'push','Text','加载COMSOL','Position',[585 813 110 26],'FontWeight','bold','BackgroundColor',[0.2 0.5 0.8],'FontColor',[1 1 1],'ButtonPushedFcn',@(~,~)loadC());
    S.lblC=uilabel(fig,'Text','','Position',[700 815 630 22],'FontColor',[0.5 0.5 0.5]);
    uilabel(fig,'Text','WavEDA:','Position',[15 788 60 22],'FontColor',[0.8 0.5 0.2],'FontWeight','bold');
    S.edtTSP=uieditfield(fig,'text','Position',[80 788 380 22],'Value','');
    uibutton(fig,'push','Text','浏览TSP','Position',[465 786 55 26],'ButtonPushedFcn',@(~,~)browseF(S.edtTSP,'*.tsp'));
    uilabel(fig,'Text','exe:','Position',[525 790 25 18],'FontSize',8);
    S.edtWExe=uieditfield(fig,'text','Position',[550 788 130 22],'Value','L:\ruanjian\waveda\WavEDA.exe');
    S.btnW=uibutton(fig,'push','Text','加载WavEDA','Position',[685 788 110 26],'FontWeight','bold','BackgroundColor',[0.8 0.5 0.2],'FontColor',[1 1 1],'ButtonPushedFcn',@(~,~)loadW());
    S.lblW=uilabel(fig,'Text','','Position',[800 788 530 22],'FontColor',[0.5 0.5 0.5]);

    %% Tab组
    tg=uitabgroup(fig,'Position',[5 170 1350 605]);
    tabC=uitab(tg,'Title','  COMSOL 仿真  '); buildTabC(tabC);
    tabW=uitab(tg,'Title','  WavEDA 仿真  '); buildTabW(tabW);
    tabV=uitab(tg,'Title','  对比分析  '); buildTabV(tabV);

    %% 按钮条
    uipanel(fig,'Title','','Position',[5 135 1350 32],'BorderType','none');
    S.btnJoint=uibutton(fig,'push','Text','▶ 联合仿真','Position',[10 136 110 30],'FontWeight','bold','BackgroundColor',[0.25 0.65 0.25],'FontColor',[1 1 1],'Enable','off','ButtonPushedFcn',@(~,~)runJoint());
    uibutton(fig,'push','Text','🗑 清日志','Position',[125 136 70 30],'ButtonPushedFcn',@(~,~)clearLog());
    S.lblStatus=uilabel(fig,'Text','就绪','Position',[205 140 500 20]);

    %% 底部日志
    S.logArea=uitextarea(fig,'Position',[5 5 1350 125],'Editable','off','FontSize',9);
    logL('=== COMSOL vs WavEDA v5 ===');

    %% ============ 工具函数 ============
    function logL(msg)
        t=['[' char(datetime('now','Format','HH:mm:ss')) '] ' msg];
        if isempty(S.logArea.Value)
            S.logArea.Value={t};
        else
            cur=cellstr(S.logArea.Value);
            S.logArea.Value=[cur;{t}];
        end
        drawnow;
    end
    function clearLog(), S.logArea.Value={}; logL('日志已清空'); end
    function browseF(edt,filter)
        [f,p]=uigetfile(filter);if isequal(f,0),return;end;edt.Value=fullfile(p,f);
    end
    function exportAx(ax)
        Ls=findobj(ax,'Type','Line');if isempty(Ls),errordlg('无曲线','提示');return;end
        [f,p]=uiputfile('*.csv','导出');if isequal(f,0),return;end;T=table();
        for i=1:length(Ls)
            xd=get(Ls(i),'XData');yd=get(Ls(i),'YData');
            if isempty(xd)||length(xd)<2,continue;end
            Tn=table(xd(:),yd(:),'VariableNames',{sprintf('X_%d',i),sprintf('Y_%d',i)});
            if isempty(T),T=Tn;else,T=[T,Tn];end
        end
        writetable(T,fullfile(p,f));msgbox(['已导出:' fullfile(p,f)],'成功');
    end

    %% ============ Tab 1: COMSOL ============
    function buildTabC(tab)
        % 参数面板: 左列居中, 带滚动
        pnlP=uipanel(tab,'Title','COMSOL 参数','Position',[5 100 330 400],'FontSize',11);S.pnlCP=pnlP;
        S.scrollC=uipanel(pnlP,'Position',[2 2 326 375],'Scrollable','on','Title','');
        uilabel(S.scrollC,'Text','加载COMSOL后显示参数','Position',[5 180 316 20],'FontColor',[0.5 0.5 0.5],'HorizontalAlignment','center');
        % 绘图区 + 右栏扫参控制
        pnlPlot=uipanel(tab,'Title','S参数','Position',[340 5 1010 595],'FontSize',11);
        S.axC=uiaxes(pnlPlot,'Position',[10 5 850 550]);xlabel(S.axC,'GHz');ylabel(S.axC,'dB');grid(S.axC,'on');hold(S.axC,'on');title(S.axC,'COMSOL');
        uilabel(pnlPlot,'Text','曲线(仿真多选/扫参单选):','Position',[870 575 150 16],'FontSize',8);
        S.lstExprC=uilistbox(pnlPlot,'Position',[870 415 130 150],'Items',{'emw.S11dB','emw.S21dB'},'FontSize',9,'Multiselect','on','Value',{'emw.S11dB'},'ValueChangedFcn',@(~,~)replotCachedC());
        uilabel(pnlPlot,'Text','参考:','Position',[870 390 40 16],'FontSize',9);
        S.edtRefC=uieditfield(pnlPlot,'numeric','Position',[910 388 45 18],'Value',-10);
        S.chkRefC=uicheckbox(pnlPlot,'Text','显示','Position',[870 372 45 18],'Value',1,'ValueChangedFcn',@(~,~)replotCachedC());
        % 扫参控制
        uilabel(pnlPlot,'Text','扫参P1:','Position',[870 348 55 18],'FontSize',9);
        S.ddCSw=uidropdown(pnlPlot,'Position',[870 328 130 20],'Items',{'(无)'},'Value','(无)','FontSize',9);
        uilabel(pnlPlot,'Text','起','Position',[870 306 18 16],'FontSize',9);
        S.edtCStart=uieditfield(pnlPlot,'numeric','Position',[888 305 48 18],'Value',1);
        uilabel(pnlPlot,'Text','止','Position',[938 306 18 16],'FontSize',9);
        S.edtCEnd=uieditfield(pnlPlot,'numeric','Position',[956 305 48 18],'Value',10);
        uilabel(pnlPlot,'Text','步','Position',[870 284 18 16],'FontSize',9);
        S.edtCN=uieditfield(pnlPlot,'numeric','Position',[888 283 32 18],'Value',3);
        uilabel(pnlPlot,'Text','P2:','Position',[870 261 25 16],'FontSize',9);
        S.ddCSw2=uidropdown(pnlPlot,'Position',[895 259 105 18],'Items',{'(无)'},'Value','(无)','FontSize',9);
        uilabel(pnlPlot,'Text','起','Position',[870 239 18 16],'FontSize',9);
        S.edtCStart2=uieditfield(pnlPlot,'numeric','Position',[888 238 48 18],'Value',1);
        uilabel(pnlPlot,'Text','止','Position',[938 239 18 16],'FontSize',9);
        S.edtCEnd2=uieditfield(pnlPlot,'numeric','Position',[956 238 48 18],'Value',10);
        uilabel(pnlPlot,'Text','步','Position',[870 217 18 16],'FontSize',9);
        S.edtCN2=uieditfield(pnlPlot,'numeric','Position',[888 216 32 18],'Value',3);
        % 额外参数 + 按钮
        S.pnlExtraC=uipanel(pnlPlot,'Position',[870 20 130 100],'BorderType','none','Title','');
        S.extraCSw={};S.extraCStart={};S.extraCEnd={};S.extraCN={};S.extraCRows=0;
        uibutton(pnlPlot,'push','Text','+参数','Position',[870 130 60 20],'FontSize',8,'ButtonPushedFcn',@(~,~)addExtraC());
        S.btnRunC=uibutton(pnlPlot,'push','Text','▶ 仿真','Position',[870 165 130 28],'FontWeight','bold','BackgroundColor',[0.2 0.5 0.8],'FontColor',[1 1 1],'Enable','off','ButtonPushedFcn',@(~,~)runC());
        S.btnSwC=uibutton(pnlPlot,'push','Text','🔄 扫参','Position',[870 200 60 24],'FontSize',9,'Enable','off','ButtonPushedFcn',@(~,~)sweepC());
        uibutton(pnlPlot,'push','Text','导出','Position',[935 200 65 24],'FontSize',9,'ButtonPushedFcn',@(~,~)exportAx(S.axC));
    end

    %% ============ Tab 2: WavEDA ============
    function buildTabW(tab)
        % 参数面板: 左列居中, 带滚动
        pnlP=uipanel(tab,'Title','WavEDA 参数','Position',[5 100 330 400],'FontSize',11);S.pnlWP=pnlP;
        S.scrollW=uipanel(pnlP,'Position',[2 2 326 375],'Scrollable','on','Title','');
        uilabel(S.scrollW,'Text','加载WavEDA后显示参数','Position',[5 180 316 20],'FontColor',[0.5 0.5 0.5],'HorizontalAlignment','center');
        % 绘图区 + 右栏
        pnlPlot=uipanel(tab,'Title','S参数','Position',[340 5 1010 595],'FontSize',11);
        S.axW=uiaxes(pnlPlot,'Position',[10 5 850 550]);xlabel(S.axW,'GHz');ylabel(S.axW,'dB');grid(S.axW,'on');hold(S.axW,'on');title(S.axW,'WavEDA');
        uilabel(pnlPlot,'Text','曲线(仿真多选/扫参单选):','Position',[870 575 150 16],'FontSize',8);
        S.lstExprW=uilistbox(pnlPlot,'Position',[870 415 130 150],'Items',{'S11_dB','S21_dB','S12_dB','S22_dB','VSWR'},'FontSize',9,'Multiselect','on','Value',{'S11_dB'},'ValueChangedFcn',@(~,~)replotCachedW());
        uilabel(pnlPlot,'Text','参考:','Position',[870 390 40 16],'FontSize',9);
        S.edtRefW=uieditfield(pnlPlot,'numeric','Position',[910 388 45 18],'Value',-10);
        S.chkRefW=uicheckbox(pnlPlot,'Text','显示','Position',[870 372 45 18],'Value',1,'ValueChangedFcn',@(~,~)replotCachedW());
        % 扫参控制
        uilabel(pnlPlot,'Text','扫参P1:','Position',[870 348 55 18],'FontSize',9);
        S.ddWSw=uidropdown(pnlPlot,'Position',[870 328 130 20],'Items',{'(无)'},'Value','(无)','FontSize',9);
        uilabel(pnlPlot,'Text','起','Position',[870 306 18 16],'FontSize',9);
        S.edtWStart=uieditfield(pnlPlot,'numeric','Position',[888 305 48 18],'Value',1);
        uilabel(pnlPlot,'Text','止','Position',[938 306 18 16],'FontSize',9);
        S.edtWEnd=uieditfield(pnlPlot,'numeric','Position',[956 305 48 18],'Value',10);
        uilabel(pnlPlot,'Text','步','Position',[870 284 18 16],'FontSize',9);
        S.edtWN=uieditfield(pnlPlot,'numeric','Position',[888 283 32 18],'Value',3);
        uilabel(pnlPlot,'Text','P2:','Position',[870 261 25 16],'FontSize',9);
        S.ddWSw2=uidropdown(pnlPlot,'Position',[895 259 105 18],'Items',{'(无)'},'Value','(无)','FontSize',9);
        uilabel(pnlPlot,'Text','起','Position',[870 239 18 16],'FontSize',9);
        S.edtWStart2=uieditfield(pnlPlot,'numeric','Position',[888 238 48 18],'Value',1);
        uilabel(pnlPlot,'Text','止','Position',[938 239 18 16],'FontSize',9);
        S.edtWEnd2=uieditfield(pnlPlot,'numeric','Position',[956 238 48 18],'Value',10);
        uilabel(pnlPlot,'Text','步','Position',[870 217 18 16],'FontSize',9);
        S.edtWN2=uieditfield(pnlPlot,'numeric','Position',[888 216 32 18],'Value',3);
        S.pnlExtraW=uipanel(pnlPlot,'Position',[870 20 130 100],'BorderType','none','Title','');
        S.extraWSw={};S.extraWStart={};S.extraWEnd={};S.extraWN={};S.extraWRows=0;
        uibutton(pnlPlot,'push','Text','+参数','Position',[870 130 60 20],'FontSize',8,'ButtonPushedFcn',@(~,~)addExtraW());
        S.btnRunW=uibutton(pnlPlot,'push','Text','▶ 仿真','Position',[870 165 130 28],'FontWeight','bold','BackgroundColor',[0.8 0.5 0.2],'FontColor',[1 1 1],'Enable','off','ButtonPushedFcn',@(~,~)runW());
        S.btnSwW=uibutton(pnlPlot,'push','Text','🔄 扫参','Position',[870 200 60 24],'FontSize',9,'Enable','off','ButtonPushedFcn',@(~,~)sweepW());
        uibutton(pnlPlot,'push','Text','导出','Position',[935 200 65 24],'FontSize',9,'ButtonPushedFcn',@(~,~)exportAx(S.axW));
    end

    %% ============ Tab 3: 对比 ============
    function buildTabV(tab)
        S.axV=uiaxes(tab,'Position',[10 5 1100 540]);xlabel(S.axV,'GHz');ylabel(S.axV,'dB');grid(S.axV,'on');hold(S.axV,'on');title(S.axV,'COMSOL(蓝) vs WavEDA(橙)');
        uilabel(tab,'Text','曲线:','Position',[1120 560 40 18],'FontSize',9);
        S.chkVS11=uicheckbox(tab,'Text','S11','Position',[1120 540 50 18],'Value',1);
        S.chkVS21=uicheckbox(tab,'Text','S21','Position',[1120 522 50 18],'Value',1);
        S.chkDeltaV=uicheckbox(tab,'Text','Δ','Position',[1175 540 40 18],'Value',0);
        uibutton(tab,'push','Text','🔄刷新','Position',[1120 490 150 26],'ButtonPushedFcn',@(~,~)replotV());
        uibutton(tab,'push','Text','📈导出','Position',[1120 458 150 26],'ButtonPushedFcn',@(~,~)exportAx(S.axV));
        S.tblDelta=uitable(tab,'Position',[1120 50 220 395],'ColumnName',{'指标','C','W','Δ'},'ColumnWidth',{60,50,50,50},'FontSize',8);
    end

    %% ============ 加载 ============
    function loadC()
        path=S.edtC.Value;if isempty(path)||~isfile(path),errordlg('文件不存在','错误');return;end
        try
            S.modelC=mphload(path);S.lblC.Text=['COMSOL: ' path];S.lblC.Tooltip=path;logL(['COMSOL: ' path]);
            names={};try names=cell(S.modelC.param.varnames());catch,try names=cell(S.modelC.param.getNames());catch,end,end
            delete(S.scrollC.Children);
            if isempty(names)
                uilabel(S.scrollC,'Text','无参数变量','Position',[5 270 326 20],'FontColor',[0.5 0.5 0.5]);S.fieldsC={};
            else
                n=length(names);h=n*32+60;  % 底部留白, 最后参数不裁切
                items={'(无)'};S.fieldsC={};
                for i=1:n
                    nm=strtrim(names{i});if isempty(nm),continue;end
                    try vs=char(S.modelC.param.get(nm));v=str2double(regexp(vs,'[\d.\-]+','match','once'));catch,v=1;end
                    if isnan(v),v=1;end;y=h-20-i*32;
                    uilabel(S.scrollC,'Text',nm,'Position',[5 y+8 120 18],'FontSize',10);
                    edt=uieditfield(S.scrollC,'numeric','Position',[130 y+5 55 20],'Value',v,'FontSize',10);
                    S.fieldsC{i}=struct('name',nm,'field',edt);items{end+1}=nm;
                end
                S.ddCSw.Items=items;S.ddCSw2.Items=items;
            end
            S.btnRunC.Enable='on';S.btnSwC.Enable='on';S.btnJoint.Enable='on';logL(sprintf('  %d 参数',length(names)));
        catch ME,logL(['COMSOL失败:' ME.message]);errordlg(ME.message,'错误');end
    end

    function loadW()
        tf=S.edtTSP.Value;if isempty(tf)||~isfile(tf),errordlg('TSP不存在','错误');return;end
        S.wavPath=tf;S.wavExe=S.edtWExe.Value;S.infoW=parseT(tf);
        S.lblW.Text=sprintf('WavEDA: %d参数',length(S.infoW.params));logL(['WavEDA: ' tf]);
        % 清除旧参数控件
        delete(S.scrollW.Children);
        if isempty(S.infoW.params)
            uilabel(S.scrollW,'Text','无参数变量','Position',[5 270 326 20],'FontColor',[0.5 0.5 0.5]);S.fieldsW={};
        else
            n=length(S.infoW.params);h=n*32+60;
            items={'(无)'};S.fieldsW={};
            for i=1:n
                nm=S.infoW.params(i).name;v=str2double(regexp(S.infoW.params(i).expression,'[\d.\-]+','match','once'));
                if isnan(v),v=1;end;y=h-20-i*32;
                uilabel(S.scrollW,'Text',nm,'Position',[5 y+8 120 18],'FontSize',10);
                edt=uieditfield(S.scrollW,'numeric','Position',[130 y+5 55 20],'Value',v,'FontSize',10);
                S.fieldsW{i}=struct('name',nm,'field',edt);items{end+1}=nm;
            end
            S.ddWSw.Items=items;S.ddWSw2.Items=items;
        end
        S.btnRunW.Enable='on';S.btnSwW.Enable='on';S.btnJoint.Enable='on';logL(sprintf('  %d 参数',length(S.infoW.params)));
    end

    function info=parseT(tspFile)
        info=struct();info.params=struct('name',{},'expression',{});
        try
            tree=xmlread(tspFile);root=tree.getDocumentElement;vns=root.getElementsByTagName('var');
            for i=1:vns.getLength,v=vns.item(i-1);try info.params(end+1).name=char(v.getAttribute('name'));catch,continue;end
                try info.params(end).expression=char(v.getAttribute('expression'));catch,end;end
        catch
            txt=fileread(tspFile);vm=regexp(txt,'<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"','tokens');
            for i=1:length(vm),info.params(i)=struct('name',vm{i}{1},'expression',vm{i}{2});end
        end
    end

    %% ============ 仿真 ============
    function applyC()
        if~isfield(S,'fieldsC'),return;end
        for i=1:length(S.fieldsC),if~isempty(S.fieldsC{i}),try S.modelC.param.set(S.fieldsC{i}.name,num2str(S.fieldsC{i}.field.Value));catch,end;end,end
    end

    function runC()
        if~isfield(S,'modelC'),return;end;applyC();S.lblStatus.Text='⏳ COMSOL...';drawnow;
        if isfield(S,'fieldsC'),for i=1:length(S.fieldsC),if~isempty(S.fieldsC{i})
            logL(sprintf('  %s = %s',S.fieldsC{i}.name,num2str(S.fieldsC{i}.field.Value)));
        end,end,end
        logL('COMSOL开始求解...');
        S.pb=uiprogressdlg(fig,'Title','COMSOL','Message','仿真中...','Indeterminate','on');
        try
            t0=tic;S.modelC.study('std1').run();e=toc(t0);try close(S.pb);catch,end;
            S.lblStatus.Text=sprintf('COMSOL ✓ (%.0fs)',e);logL(sprintf('COMSOL完成 (%.1fs)',e));
            f=mphglobal(S.modelC,'freq')/1e9;s11=mphglobal(S.modelC,'emw.S11dB');
            try s21=mphglobal(S.modelC,'emw.S21dB');catch,s21=[];end
            S.dC=struct('freq',f,'S11',s11,'S21',s21);
            logL(sprintf('  S11: %d频点, min=%.2f dB @ %.3f GHz',length(f),min(s11),f(s11==min(s11))));
            % 根据选中的表达式列表绘图
            cla(S.axC);hold(S.axC,'on');legends={};colors=lines(length(S.lstExprC.Value));
            for ei=1:length(S.lstExprC.Value)
                en=S.lstExprC.Value{ei};c=colors(ei,:);
                try
                    yD=mphglobal(S.modelC,en);
                    plot(S.axC,f,yD,'-','Color',c,'LineWidth',1.5);legends{end+1}=en;
                catch,logL(['  跳过: ' en ' (无法提取)']);end
            end
            hold(S.axC,'off');
            if S.chkRefC.Value,yline(S.axC,S.edtRefC.Value,'k--','LineWidth',0.5);end
            xlabel(S.axC,'GHz');grid(S.axC,'on');
            if~isempty(legends),legend(S.axC,legends,'Location','best','FontSize',8);end;title(S.axC,'COMSOL');
            replotV();
        catch ME,try close(S.pb);catch,end;logL(['COMSOL ✗: ' ME.message]);errordlg(ME.message,'错误');end
    end

    function runW()
        if~isfield(S,'infoW'),return;end;S.lblStatus.Text='⏳ WavEDA...';drawnow;logL('WavEDA开始仿真...');
        % 记录当前参数
        if isfield(S,'fieldsW'),for i=1:length(S.fieldsW),if~isempty(S.fieldsW{i})
            logL(sprintf('  %s = %s',S.fieldsW{i}.name,num2str(S.fieldsW{i}.field.Value)));
        end,end,end
        portF=fullfile(S.workDir,'cmp_p.txt');scr=fullfile(S.workDir,'cmp_s.xml');
        fid=fopen(scr,'w');fprintf(fid,'<?xml version="1.0"?>\n<script version="1.0">\n');
        fprintf(fid,'  <command cmdType="load" obj1="project" file="%s" />\n',S.wavPath);
        if isfield(S,'fieldsW'),for i=1:length(S.fieldsW),if~isempty(S.fieldsW{i})
            fprintf(fid,'  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n',S.fieldsW{i}.name,num2str(S.fieldsW{i}.field.Value));
        end,end,end
        fprintf(fid,'  <command cmdType="delete" obj1="mesh" />\n');
        fprintf(fid,'  <command cmdType="sim" solver="auto" />\n');
        fprintf(fid,'  <command cmdType="export" obj1="result" obj2="port" name="Port_S_data_1" file="%s" />\n',portF);
        fprintf(fid,'  <command cmdType="close" obj1="project" />\n');fprintf(fid,'  <command cmdType="close" obj1="gui" />\n');
        fprintf(fid,'</script>\n');fclose(fid);
        % 清理锁文件
        tspDir=fullfile(fileparts(S.wavPath));
        lfs=dir(fullfile(tspDir,'*.lock'));for i=1:numel(lfs),try delete(fullfile(lfs(i).folder,lfs(i).name));catch,end,end
        S.pb=uiprogressdlg(fig,'Title','WavEDA','Message','仿真中...','Indeterminate','on');
        try
            t0=tic;[st,~]=system(sprintf('"%s" "script=%s"',S.wavExe,scr));e=toc(t0);
            pause(0.3);
            lfsA=dir(fullfile(tspDir,'*.lock'));for i=1:numel(lfsA),try delete(fullfile(lfsA(i).folder,lfsA(i).name));catch,end,end
            try delete(scr);catch,end;try close(S.pb);catch,end;
            S.lblStatus.Text=sprintf('WavEDA ✓ (%.0fs)',e);logL(sprintf('WavEDA完成 (%.1fs, exit=%d)',e,st));
            if isfile(portF),raw=load(portF);try delete(portF);catch,end
                S.dW=struct('freq',raw(:,1),'S11',raw(:,2));if size(raw,2)>=3,S.dW.S21=raw(:,3);end;if size(raw,2)>=4,S.dW.S12=raw(:,4);end;if size(raw,2)>=5,S.dW.S22=raw(:,5);end
                plotWavCurves(S.axW,S.dW,S.lstExprW.Value,S.chkRefW.Value,S.edtRefW.Value);
                logL(sprintf('  S11: %d频点, min=%.2f dB @ %.3f GHz',size(raw,1),min(raw(:,2)),raw(raw(:,2)==min(raw(:,2)),1)));
                replotV();
            else,logL('WavEDA: ✗ 无输出文件 (TSP需预配置Port_S_data_1导出节点)');end
        catch ME,try close(S.pb);catch,end;try delete(scr);catch,end;logL(['WavEDA ✗: ' ME.message]);errordlg(ME.message,'错误');end
    end

    function plotWavCurves(ax,dW,exprs,showRef,refVal)
        % 根据选中的表达式列表绘制WavEDA曲线
        cla(ax);hold(ax,'on');legends={};colors=lines(length(exprs));
        for ei=1:length(exprs)
            en=exprs{ei};c=colors(ei,:);
            switch en
                case 'S11_dB',plot(ax,dW.freq,dW.S11,'-','Color',c,'LineWidth',1.5);legends{end+1}='S11';
                case 'S21_dB',if isfield(dW,'S21')&&~isempty(dW.S21),plot(ax,dW.freq,dW.S21,'--','Color',c,'LineWidth',1.2);legends{end+1}='S21';end
                case 'S12_dB',if isfield(dW,'S12')&&~isempty(dW.S12),plot(ax,dW.freq,dW.S12,':','Color',c,'LineWidth',1);legends{end+1}='S12';end
                case 'S22_dB',if isfield(dW,'S22')&&~isempty(dW.S22),plot(ax,dW.freq,dW.S22,'-.','Color',c,'LineWidth',1);legends{end+1}='S22';end
                case 'VSWR',sl=10.^(dW.S11/20);vswr=(1+abs(sl))./(1-abs(sl));plot(ax,dW.freq,vswr,'-','Color',c,'LineWidth',1);legends{end+1}='VSWR';
            end
        end
        hold(ax,'off');
        if showRef,yline(ax,refVal,'k--','LineWidth',0.5);end
        xlabel(ax,'GHz');grid(ax,'on');
        if~isempty(legends),legend(ax,legends,'Location','best','FontSize',8);end
        title(ax,'WavEDA');
    end
    function replotCachedC()
        % 从缓存数据重绘COMSOL曲线 (无需重新仿真)
        if~isfield(S,'dC')||isempty(S.dC),return;end
        cla(S.axC);hold(S.axC,'on');legends={};colors=lines(length(S.lstExprC.Value));
        for ei=1:length(S.lstExprC.Value)
            en=S.lstExprC.Value{ei};c=colors(ei,:);
            switch en
                case 'emw.S11dB',if isfield(S.dC,'S11')&&~isempty(S.dC.S11),plot(S.axC,S.dC.freq,S.dC.S11,'-','Color',c,'LineWidth',1.5);legends{end+1}='S11';end
                case 'emw.S21dB',if isfield(S.dC,'S21')&&~isempty(S.dC.S21),plot(S.axC,S.dC.freq,S.dC.S21,'--','Color',c,'LineWidth',1.2);legends{end+1}='S21';end
            end
        end
        hold(S.axC,'off');
        if S.chkRefC.Value,yline(S.axC,S.edtRefC.Value,'k--','LineWidth',0.5);end
        xlabel(S.axC,'GHz');grid(S.axC,'on');
        if~isempty(legends),legend(S.axC,legends,'Location','best','FontSize',8);end;title(S.axC,'COMSOL');
    end
    function replotCachedW()
        % 从缓存数据重绘WavEDA曲线 (无需重新仿真)
        if~isfield(S,'dW')||isempty(S.dW),return;end
        plotWavCurves(S.axW,S.dW,S.lstExprW.Value,S.chkRefW.Value,S.edtRefW.Value);
    end
    function runJoint(),runC();runW();end

    %% ============ 扫参 ============
    function sweepC()
        swP={};swV={};
        for si=1:2
            dd=eval(['S.ddCSw' iff(si>1,'2','')]);if dd.Value~="(无)",swP{end+1}=dd.Value;swV{end+1}=linspace(eval(['S.edtCStart' iff(si>1,'2','') '.Value']),eval(['S.edtCEnd' iff(si>1,'2','') '.Value']),eval(['S.edtCN' iff(si>1,'2','') '.Value']));end
        end
        if isfield(S,'extraCSw'),for ri=1:length(S.extraCSw),if S.extraCSw{ri}.Value~="(无)",swP{end+1}=S.extraCSw{ri}.Value;swV{end+1}=linspace(S.extraCStart{ri}.Value,S.extraCEnd{ri}.Value,S.extraCN{ri}.Value);end,end,end
        if isempty(swP),errordlg('至少选一个参数','提示');return;end
        T=prod(cellfun(@length,swV));logL(sprintf('COMSOL扫参: %s (%d组合)',strjoin(swP,'×'),T));
        [grids{1:length(swV)}]=ndgrid(swV{:});cla(S.axC);hold(S.axC,'on');colors=lines(min(T,30));legends={};li=1;
        S.pb=uiprogressdlg(fig,'Title','COMSOL扫参','Message',sprintf('0/%d',T),'Value',0);
        % 扫参只用一个表达式
        swExpr='emw.S11dB';if~isempty(S.lstExprC.Value),swExpr=S.lstExprC.Value{1};end
        for idx=1:T
            lbl='';for di=1:length(swP),v=grids{di}(idx);pn=swP{di};
                try
                    orig=char(S.modelC.param.get(pn));unit=regexp(orig,'\[.*\]','match','once');
                    if~isempty(unit),S.modelC.param.set(pn,sprintf('%.6g%s',v,unit));
                    else,S.modelC.param.set(pn,num2str(v));end
                catch,S.modelC.param.set(pn,num2str(v));end
                lbl=[lbl sprintf('%s%s=%.3g',iff(di>1,', ',''),pn,v)];
            end
            try S.pb.Message=sprintf('%d/%d: %s',idx,T,lbl);S.pb.Value=idx/T;drawnow;catch,end
            try
                try S.modelC.sol('sol1').feature().remove('v1');catch,end
                S.modelC.sol('sol1').createAutoSequence('std1');
                S.modelC.study('std1').run();
                f=mphglobal(S.modelC,'freq')/1e9;yD=mphglobal(S.modelC,swExpr);
                plot(S.axC,f,yD,'-','Color',colors(li,:),'LineWidth',1);legends{li}=lbl;li=li+1;
                logL(sprintf('  [%d/%d] %s: ✓ (min=%.2f)',idx,T,lbl,min(yD)));
            catch ME,logL(sprintf('  [%d/%d] %s: ✗ %s',idx,T,lbl,ME.message));end
        end
        try close(S.pb);catch,end;hold(S.axC,'off');xlabel(S.axC,'GHz');grid(S.axC,'on');
        if~isempty(legends),legend(S.axC,legends,'Location','bestoutside','FontSize',6);end
        title(S.axC,sprintf('COMSOL扫参: %s (%s)',strjoin(swP,' × '),swExpr));logL(sprintf('COMSOL扫参完成: %d/%d 成功',li-1,T));
    end

    function sweepW()
        swP={};swV={};
        for si=1:2
            dd=eval(['S.ddWSw' iff(si>1,'2','')]);if dd.Value~="(无)",swP{end+1}=dd.Value;swV{end+1}=linspace(eval(['S.edtWStart' iff(si>1,'2','') '.Value']),eval(['S.edtWEnd' iff(si>1,'2','') '.Value']),eval(['S.edtWN' iff(si>1,'2','') '.Value']));end
        end
        if isfield(S,'extraWSw'),for ri=1:length(S.extraWSw),if S.extraWSw{ri}.Value~="(无)",swP{end+1}=S.extraWSw{ri}.Value;swV{end+1}=linspace(S.extraWStart{ri}.Value,S.extraWEnd{ri}.Value,S.extraWN{ri}.Value);end,end,end
        if isempty(swP),errordlg('至少选一个参数','提示');return;end
        T=prod(cellfun(@length,swV));logL(sprintf('WavEDA扫参: %s (%d组合)',strjoin(swP,'×'),T));
        [grids{1:length(swV)}]=ndgrid(swV{:});cla(S.axW);hold(S.axW,'on');colors=lines(min(T,30));legends={};li=1;
        S.pb=uiprogressdlg(fig,'Title','WavEDA扫参','Message',sprintf('0/%d',T),'Value',0);
        % 扫参绘图的表达式: 用列表第一个选中的, 默认S11_dB
        % 扫参只用一个表达式
        swExpr='S11_dB';if~isempty(S.lstExprW.Value),swExpr=S.lstExprW.Value{1};end
        % 收集非扫参的基础参数值
        baseVals=struct();if isfield(S,'fieldsW'),for i=1:length(S.fieldsW),if~isempty(S.fieldsW{i}),baseVals.(S.fieldsW{i}.name)=num2str(S.fieldsW{i}.field.Value);end,end,end
        tspDir=fullfile(fileparts(S.wavPath));
        for idx=1:T
            lbl='';for di=1:length(swP),v=grids{di}(idx);pn=swP{di};lbl=[lbl sprintf('%s%s=%.3g',iff(di>1,', ',''),pn,v)];end
            try S.pb.Message=sprintf('%d/%d: %s',idx,T,lbl);S.pb.Value=idx/T;drawnow;catch,end
            try
                lfsB=dir(fullfile(tspDir,'*.lock'));for lj=1:numel(lfsB),try delete(fullfile(lfsB(lj).folder,lfsB(lj).name));catch,end,end
                pF=fullfile(S.workDir,sprintf('ws_p%d.txt',idx));scr=fullfile(S.workDir,sprintf('ws_s%d.xml',idx));
                fid=fopen(scr,'w');fprintf(fid,'<?xml version="1.0"?>\n<script version="1.0">\n');
                fprintf(fid,'  <command cmdType="load" obj1="project" file="%s" />\n',S.wavPath);
                % 写入非扫参的基础参数
                fnBase=fieldnames(baseVals);
                for bi=1:length(fnBase)
                    pnB=fnBase{bi};
                    if~any(strcmp(pnB,swP))
                        fprintf(fid,'  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n',pnB,baseVals.(pnB));
                    end
                end
                % 写入扫参
                for di=1:length(swP),fprintf(fid,'  <command cmdType="modify" obj1="var" name="%s" value="%s" />\n',swP{di},num2str(grids{di}(idx)));end
                fprintf(fid,'  <command cmdType="delete" obj1="mesh" />\n');fprintf(fid,'  <command cmdType="sim" solver="auto" />\n');
                fprintf(fid,'  <command cmdType="export" obj1="result" obj2="port" name="Port_S_data_1" file="%s" />\n',pF);
                fprintf(fid,'  <command cmdType="close" obj1="project" />\n');fprintf(fid,'  <command cmdType="close" obj1="gui" />\n');
                fprintf(fid,'</script>\n');fclose(fid);
                logL(sprintf('  [%d/%d] %s: 运行...',idx,T,lbl));
                [st,~]=system(sprintf('"%s" "script=%s"',S.wavExe,scr));
                pause(0.3);
                lfsA=dir(fullfile(tspDir,'*.lock'));for lj=1:numel(lfsA),try delete(fullfile(lfsA(lj).folder,lfsA(lj).name));catch,end,end
                if isfile(pF)
                    raw=load(pF);
                    % 单表达式扫参绘图
                    yVals=raw(:,2);  % 默认S11_dB
                    switch swExpr
                        case 'S11_dB',yVals=raw(:,2);
                        case 'S21_dB',if size(raw,2)>=3,yVals=raw(:,3);end
                        case 'S12_dB',if size(raw,2)>=4,yVals=raw(:,4);end
                        case 'S22_dB',if size(raw,2)>=5,yVals=raw(:,5);end
                        case 'VSWR',sl=10.^(raw(:,2)/20);yVals=(1+abs(sl))./(1-abs(sl));
                    end
                    plot(S.axW,raw(:,1),yVals,'-','Color',colors(li,:),'LineWidth',1);legends{li}=lbl;li=li+1;
                    logL(sprintf('  [%d/%d] %s: ✓ (exit=%d, %d频点)',idx,T,lbl,st,size(raw,1)));
                    try delete(pF);catch,end
                else
                    logL(sprintf('  [%d/%d] %s: ✗ 无输出 (exit=%d)',idx,T,lbl,st));
                end
                try delete(scr);catch,end
            catch ME,logL(sprintf('  [%d/%d] %s: ✗ %s',idx,T,lbl,ME.message));end
        end
        try close(S.pb);catch,end;hold(S.axW,'off');xlabel(S.axW,'GHz');grid(S.axW,'on');
        if~isempty(legends),legend(S.axW,legends,'Location','bestoutside','FontSize',6);end
        title(S.axW,sprintf('WavEDA扫参: %s (%s)',strjoin(swP,' × '),swExpr));logL(sprintf('WavEDA扫参完成: %d/%d 成功',li-1,T));
    end

    function r=iff(cond,a,b),if cond,r=a;else,r=b;end,end
    function addExtraC()
        S.extraCRows=S.extraCRows+1;r=S.extraCRows;y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraC,'Position',[2 y 60 16],'Items',S.ddCSw.Items,'Value','(无)','FontSize',7);
        S.extraCSw{r}=dd;S.extraCStart{r}=uieditfield(S.pnlExtraC,'numeric','Position',[64 y 24 16],'Value',1);
        S.extraCEnd{r}=uieditfield(S.pnlExtraC,'numeric','Position',[90 y 24 16],'Value',10);
        S.extraCN{r}=uieditfield(S.pnlExtraC,'numeric','Position',[116 y 16 14],'Value',2);
    end
    function addExtraW()
        S.extraWRows=S.extraWRows+1;r=S.extraWRows;y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraW,'Position',[2 y 60 16],'Items',S.ddWSw.Items,'Value','(无)','FontSize',7);
        S.extraWSw{r}=dd;S.extraWStart{r}=uieditfield(S.pnlExtraW,'numeric','Position',[64 y 24 16],'Value',1);
        S.extraWEnd{r}=uieditfield(S.pnlExtraW,'numeric','Position',[90 y 24 16],'Value',10);
        S.extraWN{r}=uieditfield(S.pnlExtraW,'numeric','Position',[116 y 16 14],'Value',2);
    end

    function replotV()
        if~isfield(S,'dC')||~isfield(S,'dW'),return;end
        cla(S.axV);hold(S.axV,'on');legends={};
        if S.chkVS11.Value,plot(S.axV,S.dC.freq,S.dC.S11,'b-','LineWidth',1.5);legends{end+1}='C-S11';plot(S.axV,S.dW.freq,S.dW.S11,'-','Color',[0.8 0.4 0],'LineWidth',1.2);legends{end+1}='W-S11';end
        if S.chkVS21.Value&&isfield(S.dC,'S21')&&~isempty(S.dC.S21)&&isfield(S.dW,'S21')&&~isempty(S.dW.S21),plot(S.axV,S.dC.freq,S.dC.S21,'b--','LineWidth',1);legends{end+1}='C-S21';plot(S.axV,S.dW.freq,S.dW.S21,'--','Color',[0.9 0.6 0],'LineWidth',1);legends{end+1}='W-S21';end
        if S.chkDeltaV.Value,w_int=interp1(S.dW.freq,S.dW.S11,S.dC.freq,'linear');plot(S.axV,S.dC.freq,S.dC.S11-w_int,'r:','LineWidth',1);legends{end+1}='ΔS11';end
        hold(S.axV,'off');xlabel(S.axV,'GHz');ylabel(S.axV,'dB');grid(S.axV,'on');legend(S.axV,legends,'Location','best','FontSize',8);title(S.axV,'COMSOL vs WavEDA');
        [~,iC]=min(S.dC.S11);[~,iW]=min(S.dW.S11);S.tblDelta.Data={'f0(GHz)',sprintf('%.3f',S.dC.freq(iC)),sprintf('%.3f',S.dW.freq(iW)),sprintf('%.1fM',abs(S.dC.freq(iC)-S.dW.freq(iW))*1000);'S11min',sprintf('%.2f',min(S.dC.S11)),sprintf('%.2f',min(S.dW.S11)),sprintf('%.2f',abs(min(S.dC.S11)-min(S.dW.S11)))};
    end
end
