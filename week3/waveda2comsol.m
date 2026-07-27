function waveda2comsol(tspFile, options)
%   waveda2comsol('xxx.tsp')       → 直接生成 .mph, 不返回对象, 不锁文件
%% waveda2comsol — WavEDA .tsp → COMSOL .mph 自动迁移脚本
%   model = waveda2comsol('xxx.tsp')
%   model = waveda2comsol('xxx.tsp', 'python')   % 强制 Python 解析
%   model = waveda2comsol('xxx.tsp', 'matlab')   % 强制 MATLAB 解析
%
%   STP 几何: 自动查找同目录 .stp/.step 文件并导入
%   参数:     从 <variables> 自动提取
%   材料:     从 <material> + <em-material> 自动提取
%   频点:     从 <frequency-pulse type="freq-domain"> 自动提取
%   端口:     从 <lumped-port> / <wave-port> 自动提取
%
%   ⚠ 需要手动完成:
%     1. 在 COMSOL GUI 中点击端口面/接地板/贴片边界
%     2. 右键 Study 1 → 计算

    if nargin < 1
        [f, p] = uigetfile('*.tsp', '选择 WavEDA 工程');
        if isequal(f,0), return; end
        tspFile = fullfile(p, f);
    end
    if nargin < 2, options = 'auto'; end
    if ~isfile(tspFile), error('TSP文件不存在: %s', tspFile); end

    fprintf('╔══════════════════════════════════════════╗\n');
    fprintf('║  WavEDA → COMSOL  自动迁移脚本          ║\n');
    fprintf('╚══════════════════════════════════════════╝\n');
    fprintf('  输入: %s\n', tspFile);

    %% ========== 阶段1: 解析 TSP ==========
    fprintf('\n── 阶段1: 解析 TSP ──\n');
    [data, parseMethod] = parseTSP(tspFile, options);
    fprintf('  解析方式: %s\n', parseMethod);
    fprintf('  变量: %d | 材料: %d | 频段: %d | 端口: %d | STP: %s\n', ...
        length(fieldnames(data.vars)), length(data.materials), ...
        length(data.freq), length(data.ports), ...
        condstr(data.hasSTP, data.stpFile, '未找到'));

    %% ========== 阶段2: 构建模型 ==========
    fprintf('\n── 阶段2: 构建 COMSOL 模型 ──\n');
    model = buildModel(data);

    %% ========== 阶段3: 保存 + 输出清单 ==========
    [~, name] = fileparts(tspFile);
    outDir = fileparts(tspFile);
    ts = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    mphPath = fullfile(outDir, [name '_COMSOL_' ts '.mph']);
    model.save(mphPath);
    % 释放模型锁, 允许GUI打开编辑
    try ModelUtil.remove(model.tag()); catch, end
    fprintf('\n✅ 已保存: %s\n', mphPath);

    printChecklist(data, mphPath);
end

%% ================================================================
%  阶段1: TSP 解析器
%% ================================================================

function [data, method] = parseTSP(tspFile, mode)
    data = struct(); method = '';

    tspDir = fileparts(tspFile);
    [~, baseName] = fileparts(tspFile);

    if strcmp(mode, 'auto') || strcmp(mode, 'python')
        try
            data = parseViaPython(tspFile, tspDir, baseName);
            if ~isempty(data)
                method = 'Python (waveda-tsp-parser)';
                return;
            end
        catch ME
            fprintf(2, '  Python 模式失败: %s\n  回退 MATLAB 模式\n', ME.message);
        end
    end

    data = parseViaML(tspFile, tspDir, baseName);
    method = 'MATLAB (waveda_tsp + regexp)';
end

function data = parseViaPython(tspFile, tspDir, baseName)
    % 直接加路径, 无需 pip install (库零依赖)
    srcPath = 'L:/COMSOL_prj/script_control_prg/tsp_extract/waveda-tsp-parser(1)/waveda-tsp-parser/src';
    if count(py.sys.path, srcPath) == 0
        insert(py.sys.path, int32(0), srcPath);
    end
    parser = py.waveda_tsp_parser.TSPParser(tspFile);
    pyData = parser.parse();

    data = struct();
    data.tspFile = tspFile;
    data.name    = string(pyData{'case_name'});

    % 变量
    data.vars = struct();
    pyVars = pyData{'variables'};
    keys = cell(pyVars.keys());
    for i = 1:length(keys)
        k = string(keys{i});
        data.vars.(matlab.lang.makeValidName(k)) = double(pyVars{keys{i}});
    end

    % 材料
    data.materials = {};
    pyMats = pyData{'materials'};
    for i = 1:length(pyMats)
        m = pyMats{i};
        data.materials{i} = struct('name', string(m.name), ...
            'epsr', double(m.epsilon_r), 'em_type', string(m.em_type));
    end

    % 频段 (只取 EM 频域)
    data.freq = {};
    pySweeps = pyData{'frequency_sweeps'};
    for i = 1:length(pySweeps)
        s = pySweeps{i};
        if string(s.physics_type) == "EM" && string(s.sweep_type) == "freq-domain"
            data.freq{end+1} = struct('start', double(s.start), ...
                'stop', double(s.end), 'step', double(s.step), ...
                'points', double(s.points));
        end
    end

    % 端口
    data.ports = {};
    pyPorts = pyData{'ports'};
    for i = 1:length(pyPorts)
        p = pyPorts{i};
        data.ports{i} = struct('name', string(p.get('name','')), ...
            'resistance', string(p.get('resistance','50')));
    end

    % STP
    stepVal = pyData{'step_file'};
    if isa(stepVal, 'py.NoneType') || string(stepVal) == ""
        data.hasSTP = false; data.stpFile = '';
    else
        data.hasSTP = true; data.stpFile = string(stepVal);
    end

    data.units = struct('length','mm','freq','GHz');
    try data.units.length = string(pyData{'units'}{'length'}); catch, end
    try data.units.freq   = string(pyData{'units'}{'freq'});   catch, end
end

function data = parseViaML(tspFile, tspDir, baseName)
    % MATLAB 解析: 优先 xmlread, 失败回退 regexp
    data = struct();
    data.tspFile = tspFile;
    data.name    = baseName;

    % 先试 xmlread (更可靠, 处理任意属性顺序)
    parseOK = false;
    try
        tree = xmlread(tspFile);
        root = tree.getDocumentElement;
        parseOK = true;
    catch
        % TSP 可能有尾部垃圾数据, 切掉重试
        try
            txt = fileread(tspFile);
            closeIdx = strfind(txt, '</project>');
            if ~isempty(closeIdx)
                txt = txt(1:closeIdx(end)+length('</project>')-1);
            end
            tmpFile = [tempname '.xml'];
            fid = fopen(tmpFile, 'w'); fwrite(fid, txt, 'char'); fclose(fid);
            tree = xmlread(tmpFile); delete(tmpFile);
            root = tree.getDocumentElement;
            parseOK = true;
        catch
        end
    end

    if parseOK

        % 变量
        data.vars = struct();
        varNodes = root.getElementsByTagName('var');
        for i = 1:varNodes.getLength
            v = varNodes.item(i-1);
            vn = char(v.getAttribute('name'));
            ve = char(v.getAttribute('expression'));
            vv = str2double(regexp(ve, '[\d.\-]+', 'match', 'once'));
            if ~isnan(vv) && ~isempty(vn)
                data.vars.(matlab.lang.makeValidName(vn)) = vv;
            end
        end

        % 材料
        data.materials = {};
        matNodes = root.getElementsByTagName('material');
        for i = 1:matNodes.getLength
            m = matNodes.item(i-1);
            mn = char(m.getAttribute('name'));
            emNodes = m.getElementsByTagName('em-material');
            epsr = 1; emType = 'Normal';
            if emNodes.getLength > 0
                em = emNodes.item(0);
                emReg = char(em.getAttribute('EM-regular'));
                parts = strsplit(emReg, ',');
                epsr = str2double(strtrim(parts{1}));
                emType = char(em.getAttribute('type'));
            end
            data.materials{i} = struct('name',mn,'epsr',epsr,'em_type',emType);
        end

        % 频段 (EM + freq-domain)
        data.freq = {};
        pulseNodes = root.getElementsByTagName('frequency-pulse');
        for i = 1:pulseNodes.getLength
            p = pulseNodes.item(i-1);
            ptype = char(p.getAttribute('physics-type'));
            ftype = char(p.getAttribute('type'));
            if contains(ptype,'EM') && contains(ftype,'freq')
                fs = struct();
                fs.start = str2double(p.getAttribute('start'));
                fs.stop  = str2double(p.getAttribute('end'));
                fs.step  = str2double(p.getAttribute('step'));
                pts = str2double(p.getAttribute('point'));
                fs.points = pts;
                data.freq{end+1} = fs;
            end
        end

        % 端口
        data.ports = {};
        portNodes = root.getElementsByTagName('lumped-port');
        for i = 1:portNodes.getLength
            p = portNodes.item(i-1);
            data.ports{i} = struct('name', char(p.getAttribute('name')), ...
                'resistance', char(p.getAttribute('resistance')));
        end

        fprintf('  [xmlread] 变量:%d 材料:%d 频段:%d 端口:%d\n', ...
            length(fieldnames(data.vars)), length(data.materials), ...
            length(data.freq), length(data.ports));
    else
        fprintf(2, '  xmlread解析失败 → 回退regexp\n');
        % ==== 正则回退 ====
        txt = fileread(tspFile);
        data.vars = struct();
        varMatches = regexp(txt, '<var\s+[^>]*name="([^"]*)"[^>]*expression="([^"]*)"', 'tokens');
        for i = 1:length(varMatches)
            vn = varMatches{i}{1};
            vv = str2double(regexp(varMatches{i}{2}, '[\d.\-]+', 'match', 'once'));
            if ~isnan(vv), data.vars.(matlab.lang.makeValidName(vn)) = vv; end
        end
        data.materials = {};
        matBlocks = regexp(txt, '<material[^>]*name="([^"]*)"[^>]*>(.*?)</material>', 'tokens');
        for i = 1:length(matBlocks)
            mn=matBlocks{i}{1}; mb=matBlocks{i}{2};
            em=regexp(mb,'EM-regular="([^"]*)"','tokens','once');
            epsr=1; if ~isempty(em), p=strsplit(em{1},','); epsr=str2double(strtrim(p{1})); end
            data.materials{i}=struct('name',mn,'epsr',epsr,'em_type','Normal');
        end
        data.freq = {};
        % 逐个提取属性(处理任意顺序)
        pulses = regexp(txt, '<frequency-pulse([^>]*)/>', 'tokens');
        for i = 1:length(pulses)
            attrs = pulses{i}{1};
            if contains(attrs, 'type="freq-domain"') && contains(attrs, 'physics-type="EM"')
                s = regexp(attrs, 'start="([^"]*)"', 'tokens', 'once');
                e = regexp(attrs, 'end="([^"]*)"', 'tokens', 'once');
                t = regexp(attrs, 'step="([^"]*)"', 'tokens', 'once');
                pn = regexp(attrs, 'point="([^"]*)"', 'tokens', 'once');
                if ~isempty(s) && ~isempty(e)
                    data.freq{end+1} = struct('start',str2double(s{1}), ...
                        'stop',str2double(e{1}), ...
                        'step',str2double(t{1}), 'points',str2double(pn{1}));
                end
            end
        end
        data.ports = {};
        portMatches = regexp(txt, '<lumped-port[^>]*name="([^"]*)"[^>]*resistance="([^"]*)"', 'tokens');
        for i = 1:length(portMatches)
            data.ports{i} = struct('name',portMatches{i}{1},'resistance',portMatches{i}{2});
        end
    end

    % STP 自动查找
    data.hasSTP = false; data.stpFile = '';
    stpPatterns = {[baseName '.stp'], [baseName '.step'], ...
        strrep(baseName,'-','_'), ['micro_patch.stp']};
    for p = stpPatterns
        candidate = fullfile(tspDir, p{1});
        if isfile(candidate)
            data.hasSTP = true; data.stpFile = candidate; break;
        end
    end
    data.units = struct('length','mm','freq','GHz');
end

%% ================================================================
%  阶段2: COMSOL 模型构建
%% ================================================================

function model = buildModel(data)
    import com.comsol.model.*; import com.comsol.model.util.*;
    model = ModelUtil.create('Model');
    model.label([data.name ' (WavEDA→COMSOL)']);

    model.component.create('comp1', true);
    comp = model.component('comp1');

    % ---- 2a. 参数 (带单位) ----
    fns = fieldnames(data.vars);
    for i = 1:length(fns)
        val = data.vars.(fns{i});
        model.param.set(fns{i}, sprintf('%.4g[mm]', val));  % WavEDA默认mm
    end
    fprintf('  参数: %d (单位: mm)\n', length(fns));

    % ---- 2b. 几何 (STP导入, 单位=mm) ----
    if data.hasSTP
        comp.geom.create('geom1', 3);
        comp.geom('geom1').lengthUnit('mm');  % ⭐ WavEDA STP 是 mm
        comp.geom('geom1').create('imp1', 'Import');
        comp.geom('geom1').feature('imp1').set('type', 'cad');
        comp.geom('geom1').feature('imp1').set('filename', data.stpFile);
        comp.geom('geom1').feature('imp1').importData;
        comp.geom('geom1').run();
        nd = comp.geom('geom1').getNDomains();
        nb = comp.geom('geom1').getNBoundaries();
        fprintf('  几何: %s → %d域, %d边界 (单位:mm)\n', data.stpFile, nd, nb);
    else
        comp.geom.create('geom1', 3);
        fprintf('  ⚠ 未找到STP — 几何需手动创建\n');
    end

    % ---- 2c. 材料 ----
    comp.material.create('mat_air', 'Common');
    comp.material('mat_air').label('Air');
    comp.material('mat_air').propertyGroup('def')...
        .set('relpermittivity',{'1','0','0','0','1','0','0','0','1'});
    comp.material('mat_air').propertyGroup('def')...
        .set('relpermeability',{'1','0','0','0','1','0','0','0','1'});
    comp.material('mat_air').propertyGroup('def')...
        .set('electricconductivity',{'0[S/m]','0','0','0','0[S/m]','0','0','0','0[S/m]'});
    comp.material('mat_air').selection().all();

    matCount = 0;
    for i = 1:length(data.materials)
        m = data.materials{i};
        if m.epsr > 1.01 && ~contains(lower(m.em_type), 'pec')
            matCount = matCount + 1;
            nm = sprintf('mat_%d', matCount);
            epsS = num2str(m.epsr);
            comp.material.create(nm, 'Common');
            comp.material(nm).label(m.name);
            comp.material(nm).propertyGroup('def')...
                .set('relpermittivity',{epsS,'0','0','0',epsS,'0','0','0',epsS});
            comp.material(nm).propertyGroup('def')...
                .set('relpermeability',{'1','0','0','0','1','0','0','0','1'});
            comp.material(nm).propertyGroup('def')...
                .set('electricconductivity',{'0[S/m]','0','0','0','0[S/m]','0','0','0','0[S/m]'});
        end
    end
    fprintf('  材料: Air(所有域) + %d种介质\n', matCount);

    % ---- 2d. 物理场 (ElectromagneticWaves 全波, 支持 LumpedPort) ----
    comp.physics.create('emw', 'ElectromagneticWaves', 'geom1');
    comp.physics('emw').label('电磁波');
    comp.mesh.create('mesh1');

    % 端口 (LumpedPort, 与 WavEDA 一致)
    for i = 1:length(data.ports)
        tag = sprintf('lport%d', i);
        comp.physics('emw').create(tag, 'LumpedPort', 2);
        comp.physics('emw').feature(tag).label(['Port' num2str(i)]);
        comp.physics('emw').feature(tag).set('SourceType', 'Power');
        % ⚠ 边界号需手动在GUI中指定
    end
    fprintf('  端口: %d (LumpedPort, 边界需手动选)\n', length(data.ports));

    % PEC 占位
    comp.physics('emw').create('pec2', 'PerfectElectricConductor', 2);
    comp.physics('emw').feature('pec2').label('PEC');
    fprintf('  PEC: 已创建 (边界需手动选)\n');

    % ---- 2e. 网格 ----
    comp.mesh('mesh1').create('ftet1', 'FreeTet');
    comp.mesh('mesh1').create('size1', 'Size');
    comp.mesh('mesh1').feature('size1').set('hauto', 4);
    comp.mesh('mesh1').run();
    fprintf('  网格: FreeTet auto=4\n');

    % ---- 2f. 求解 ----
    model.study.create('std1');
    model.study('std1').create('freq', 'Frequency');
    if ~isempty(data.freq)
        fs = data.freq{1};
        model.study('std1').feature('freq').set('plist', ...
            sprintf('range(%.4g[GHz],%.4g[GHz],%.4g[GHz])', fs.start, fs.step, fs.stop));
        fprintf('  频域: %.3g ~ %.3g GHz, step %.3g\n', fs.start, fs.stop, fs.step);
    else
        model.study('std1').feature('freq').set('plist', '1[GHz]');
        fprintf('  ⚠ 频域未检测, 默认1GHz\n');
    end

    % ---- 2g. 结果 ----
    model.result.table.create('tbl1', 'Table');
    model.result.create('pg_S11', 'PlotGroup1D');
    model.result('pg_S11').label('S参数 (dB)');
    model.result('pg_S11').create('glob1', 'Global');
    nExpr = min(length(data.ports), 2);
    exprs = cell(1, nExpr);
    for i = 1:nExpr
        exprs{i} = sprintf('emw.S%d%ddB', i, i);
    end
    model.result('pg_S11').feature('glob1').set('expr', exprs);
    fprintf('  结果: S参数绘图已配置\n');
end

%% ================================================================
%  输出: 操作清单
%% ================================================================

function printChecklist(data, mphPath)
    fprintf('\n╔══════════════════════════════════════════╗\n');
    fprintf('║  📋 手动操作清单                         ║\n');
    fprintf('╚══════════════════════════════════════════╝\n');
    fprintf('1. 打开: %s\n', mphPath);
    fprintf('2. 组件1 → 电磁波 → Port 1: 点击端口面\n');
    if length(data.ports) > 1
        fprintf('3. 组件1 → 电磁波 → Port 2: 点击端口面\n');
    end
    fprintf('4. 组件1 → 电磁波 → PEC: 点击接地板+贴片面\n');
    fprintf('5. 组件1 → 材料: 确认材料分配正确\n');
    fprintf('   - Air: 空气域 (蓝色透明)\n');
    for i = 1:length(data.materials)
        m = data.materials{i};
        if m.epsr > 1.01
            fprintf('   - %s: 对应介质域 (εr=%.2f)\n', m.name, m.epsr);
        end
    end
    fprintf('6. 右键 Study 1 → 计算\n');
    fprintf('7. 查看 结果 → S参数 (dB)\n');
end

function s = condstr(cond, t, f)
    if cond, s = t; else, s = f; end
end
