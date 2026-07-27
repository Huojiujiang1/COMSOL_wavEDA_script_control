f = open(r'L:/COMSOL_prj/script_control_prg/week3/comparison_gui.m','r',encoding='utf-8').read()

# 1. Add COMSOL extra panel + button before btnRunC
old1 = (
    "        S.edtCN2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 271 30 16], 'Value', 3);\n"
    "\n"
    "        S.btnRunC = uibutton(pnlPlot, 'push', 'Text', '"
)
new1 = (
    "        S.edtCN2 = uieditfield(pnlPlot, 'numeric', 'Position', [888 271 30 16], 'Value', 3);\n"
    "        % extra panel\n"
    "        S.pnlExtraC = uipanel(pnlPlot, 'Position', [870 35 130 110], 'BorderType', 'none', 'Title', '');\n"
    "        S.extraCSw = {}; S.extraCStart = {}; S.extraCEnd = {}; S.extraCN = {};\n"
    "        S.extraCRows = 0;\n"
    "        uibutton(pnlPlot, 'push', 'Text', '+参数', 'Position', [870 125 60 18], 'FontSize', 7, ...\n"
    "            'ButtonPushedFcn', @(~,~) addExtraC());\n"
    "\n"
    "        S.btnRunC = uibutton(pnlPlot, 'push', 'Text', '"
)
f = f.replace(old1, new1)

# 2. Move COMSOL buttons to match WavEDA layout
f = f.replace(
    "S.btnRunC = uibutton(pnlPlot, 'push', 'Text', '\u25b6 \u4eff\u771f', 'Position', [870 230 130 28]",
    "S.btnRunC = uibutton(pnlPlot, 'push', 'Text', '\u25b6 \u4eff\u771f', 'Position', [870 170 130 28]"
)
f = f.replace(
    "S.btnSwC = uibutton(pnlPlot, 'push', 'Text', '\U0001f504 \u626b\u53c2', 'Position', [870 260 60 24]",
    "S.btnSwC = uibutton(pnlPlot, 'push', 'Text', '\U0001f504 \u626b\u53c2', 'Position', [870 230 60 24]"
)
f = f.replace(
    "uibutton(pnlPlot, 'push', 'Text', '\u5bfc\u51fa', 'Position', [935 260 65 24]",
    "uibutton(pnlPlot, 'push', 'Text', '\u5bfc\u51fa', 'Position', [935 230 65 24]"
)

# 3. Add addExtraC function
oldAdd = "    function addExtraW()"
newAdd = (
    "    function addExtraC()\n"
    "        S.extraCRows=S.extraCRows+1; r=S.extraCRows; y=75-(r-1)*18;\n"
    "        dd=uidropdown(S.pnlExtraC,'Position',[2 y 60 16],'Items',S.ddCSw.Items,'Value','(无)','FontSize',7);\n"
    "        st=uieditfield(S.pnlExtraC,'numeric','Position',[64 y 24 16],'Value',1);\n"
    "        en=uieditfield(S.pnlExtraC,'numeric','Position',[90 y 24 16],'Value',10);\n"
    "        nn=uieditfield(S.pnlExtraC,'numeric','Position',[116 y 16 14],'Value',2);\n"
    "        S.extraCSw{r}=dd; S.extraCStart{r}=st; S.extraCEnd{r}=en; S.extraCN{r}=nn;\n"
    "    end\n"
    "    function addExtraW()"
)
f = f.replace(oldAdd, newAdd)

open(r'L:/COMSOL_prj/script_control_prg/week3/comparison_gui.m','w',encoding='utf-8').write(f)
print('Done')
