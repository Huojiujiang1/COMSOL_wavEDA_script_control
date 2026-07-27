import sys
f = open(r'L:/COMSOL_prj/script_control_prg/week3/comparison_gui.m','r',encoding='utf-8').read()

# Move COMSOL run button down
f = f.replace("'Position', [870 185 130 28]", "'Position', [870 170 130 28]")
f = f.replace("'Position', [870 245 60 24]", "'Position', [870 230 60 24]")
f = f.replace("'Position', [935 245 65 24]", "'Position', [935 230 65 24]")
f = f.replace("'Position', [870 50 130 110]", "'Position', [870 35 130 110]")
f = f.replace("'Position', [870 138 60 18]", "'Position', [870 125 60 18]")

# Move WavEDA buttons
f = f.replace("'Position', [870 260 60 24]", "'Position', [870 230 60 24]")
f = f.replace("'Position', [935 260 65 24]", "'Position', [935 230 65 24]")

# Add P2 for WavEDA tab
oldW = "S.btnRunW = uibutton(pnlPlot, 'push', 'Text', '"
if oldW in f:
    idx = f.index(oldW)
    # Insert before btnRunW
    insertW = (
        "% P2\n"
        "        uilabel(pnlPlot, 'Text', 'P2:', 'Position', [870 315 25 14], 'FontSize', 8);\n"
        "        S.ddWSw2 = uidropdown(pnlPlot, 'Position', [895 313 105 16], 'Items', {'(无)'}, 'Value', '(无)', 'FontSize', 8);\n"
        "        uilabel(pnlPlot, 'Text', '起', 'Position', [870 294 18 14], 'FontSize', 8);\n"
        "        S.edtWStart2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 293 48 16], 'Value', 1);\n"
        "        uilabel(pnlPlot, 'Text', '止', 'Position', [938 294 18 14], 'FontSize', 8);\n"
        "        S.edtWEnd2 = uieditfield(pnlPlot, 'numeric', 'Position', [956 293 48 16], 'Value', 10);\n"
        "        uilabel(pnlPlot, 'Text', '步', 'Position', [870 272 18 14], 'FontSize', 8);\n"
        "        S.edtWN2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 271 30 16], 'Value', 3);\n"
        "        % extra panel\n"
        "        S.pnlExtraW = uipanel(pnlPlot, 'Position', [870 35 130 110], 'BorderType', 'none', 'Title', '');\n"
        "        S.extraWSw = {}; S.extraWStart = {}; S.extraWEnd = {}; S.extraWN = {};\n"
        "        S.extraWRows = 0;\n"
        "        uibutton(pnlPlot, 'push', 'Text', '+参数', 'Position', [870 125 60 18], 'FontSize', 7, ...\n"
        "            'ButtonPushedFcn', @(~,~) addExtraW());\n"
        "        "
    )
    f = f[:idx] + insertW + f[idx:]

# Move WavEDA run btn down
f = f.replace(
    "S.btnRunW = uibutton(pnlPlot, 'push', 'Text', '▶ 仿真', 'Position', [870 290 130 28]",
    "S.btnRunW = uibutton(pnlPlot, 'push', 'Text', '▶ 仿真', 'Position', [870 170 130 28]"
)

# Update sweepW to multi-param
oldSW = "pn = S.ddWSw.Value; vs = linspace(S.edtWStart.Value, S.edtWEnd.Value, S.edtWN.Value);"
newSW = (
    "swP={}; swV={};\n"
    "        for si=1:2\n"
    "            dd=eval(['S.ddWSw' iff(si>1,num2str(si),'')]);\n"
    "            if dd.Value~=\"(无)\"\n"
    "                swP{end+1}=dd.Value;\n"
    "                swV{end+1}=linspace(eval(['S.edtWStart' iff(si>1,num2str(si),'') '.Value']),...\n"
    "                    eval(['S.edtWEnd' iff(si>1,num2str(si),'') '.Value']),...\n"
    "                    eval(['S.edtWN' iff(si>1,num2str(si),'') '.Value']));\n"
    "            end\n"
    "        end\n"
    "        if isfield(S,'extraWSw')\n"
    "            for ri=1:length(S.extraWSw)\n"
    "                if S.extraWSw{ri}.Value~=\"(无)\"\n"
    "                    swP{end+1}=S.extraWSw{ri}.Value;\n"
    "                    swV{end+1}=linspace(S.extraWStart{ri}.Value,S.extraWEnd{ri}.Value,S.extraWN{ri}.Value);\n"
    "                end\n"
    "            end\n"
    "        end\n"
    "        if isempty(swP), errordlg('至少选一个参数','提示'); return; end\n"
    "        T=prod(cellfun(@length,swV));\n"
    "        logLine(sprintf('WavEDA扫参: %s (%d组合)',strjoin(swP,'×'),T));\n"
    "        [grids{1:length(swV)}]=ndgrid(swV{:});\n"
    "        cla(S.axW); hold(S.axW,'on'); colors=lines(min(T,30)); legends={}; li=1;\n"
    "        S.pb=uiprogressdlg(fig,'Title','WavEDA扫参','Message',sprintf('0/%d',T),'Value',0);\n"
    "        for idx=1:T\n"
    "            lbl='';\n"
    "            for di=1:length(swP)\n"
    "                v=grids{di}(idx); pn=swP{di};\n"
    "                lbl=[lbl sprintf('%s%s=%.3g',iff(di>1,', ',''),pn,v)];\n"
    "            end\n"
    "            try S.pb.Message=sprintf('%d/%d: %s',idx,T,lbl); S.pb.Value=idx/T; drawnow; catch, end\n"
    "            try\n"
    "                pF = fullfile(S.workDir, sprintf('ws_p%d.txt', idx));\n"
    "                scr = fullfile(S.workDir, 'ws_s.xml');\n"
    "                fid = fopen(scr, 'w');\n"
    "                fprintf(fid, '<?xml version=\"1.0\"?>\\n<script version=\"1.0\">\\n');\n"
    "                fprintf(fid, '  <command cmdType=\"load\" obj1=\"project\" file=\"%s\" />\\n', S.wavPath);\n"
    "                for di=1:length(swP), fprintf(fid, '  <command cmdType=\"modify\" obj1=\"var\" name=\"%s\" value=\"%s\" />\\n', swP{di}, num2str(grids{di}(idx))); end\n"
    "                fprintf(fid, '  <command cmdType=\"delete\" obj1=\"mesh\" />\\n');\n"
    "                fprintf(fid, '  <command cmdType=\"sim\" solver=\"auto\" />\\n');\n"
    "                fprintf(fid, '  <command cmdType=\"export\" obj1=\"result\" obj2=\"port\" name=\"Port_S_data_1\" file=\"%s\" />\\n', pF);\n"
    "                fprintf(fid, '  <command cmdType=\"close\" obj1=\"project\" />\\n');\n"
    "                fprintf(fid, '  <command cmdType=\"close\" obj1=\"gui\" />\\n');\n"
    "                fprintf(fid, '</script>\\n'); fclose(fid);\n"
    "                system(sprintf('\"%s\" \"script=%s\"', S.wavExe, scr));\n"
    "                if isfile(pF), raw = load(pF); plot(S.axW, raw(:,1), raw(:,2), '-', 'Color', colors(li,:), 'LineWidth', 1);\n"
    "                    legends{li}=lbl; li=li+1; try delete(pF); catch, end; end\n"
    "                try delete(scr); catch, end\n"
    "            catch ME, logLine(['跳过:' ME.message]); end\n"
    "        end\n"
    "        try close(S.pb); catch, end; S.pb=[];\n"
    "        hold(S.axW, 'off'); xlabel(S.axW, 'GHz'); grid(S.axW, 'on');\n"
    "        if~isempty(legends), legend(S.axW, legends, 'Location', 'bestoutside', 'FontSize', 6); end\n"
    "        title(S.axW, sprintf('WavEDA扫参:%s', strjoin(swP, ' × ')));\n"
    "        logLine(sprintf('WavEDA扫参完成:%d/%d', li-1, T));\n"
    "    end"
)
f = f.replace(oldSW, newSW)

# Add addExtraW function
oldEnd2 = "function s=merge(pre,val,cond), if cond, s=[pre val]; else, s=''; end, end"
newEnd2 = '''function s=merge(pre,val,cond), if cond, s=[pre val]; else, s=''; end, end
    function addExtraW()
        S.extraWRows=S.extraWRows+1; r=S.extraWRows; y=75-(r-1)*18;
        dd=uidropdown(S.pnlExtraW,'Position',[2 y 60 16],'Items',S.ddWSw.Items,'Value','(无)','FontSize',7);
        st=uieditfield(S.pnlExtraW,'numeric','Position',[64 y 24 16],'Value',1);
        en=uieditfield(S.pnlExtraW,'numeric','Position',[90 y 24 16],'Value',10);
        nn=uieditfield(S.pnlExtraW,'numeric','Position',[116 y 16 14],'Value',2);
        S.extraWSw{r}=dd; S.extraWStart{r}=st; S.extraWEnd{r}=en; S.extraWN{r}=nn;
    end'''
f = f.replace(oldEnd2, newEnd2)

open(r'L:/COMSOL_prj/script_control_prg/week3/comparison_gui.m','w',encoding='utf-8').write(f)
print('Done')
