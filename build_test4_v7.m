%% build_test4_v7.m — 微带贴片天线参数化建模 (最终版)
% 来源: 官方教程 microstrip_patch_antenna_inset.m (COMSOL 6.4)
% 模式: Explicit选择 + 硬编码边界/域号 + named()
% 输出: test4_v7.mph

clear; close all;
fprintf('============================================\n');
fprintf('  test4 v7 — 微带贴片天线 (官方API模式)\n');
fprintf('============================================\n');

import com.comsol.model.*;
import com.comsol.model.util.*;
model = ModelUtil.create('test4_v7');
model.label('微带贴片天线 v7');
model.modelPath('L:\COMSOL_prj\script_control_prg\my_test');

%% ====================================================================
% 1. 全局参数
% ====================================================================
fprintf('[1/7] 定义参数...\n');

model.param.set('d',        '60[mil]',     'Substrate thickness');
model.param.set('w_line',   '3.2[mm]',     '50 ohm line width');
model.param.set('w_patch',  '53[mm]',      'Patch width');
model.param.set('l_patch',  '52[mm]',      'Patch length');          % ⬅ 扫参关键
model.param.set('w_stub',   '7[mm]',       'Tuning stub width');
model.param.set('l_stub',   '15.5[mm]',    'Tuning stub length');
model.param.set('w_sub',    '100[mm]',     'Substrate width');
model.param.set('l_sub',    '100[mm]',     'Substrate length');
model.param.set('epsr_sub', '3.38',        'Substrate permittivity'); % ⬅ 扫参关键
model.param.set('freq_min', '1.545[GHz]',  'Minimum frequency');
model.param.set('freq_max', '1.605[GHz]',  'Maximum frequency');
model.param.set('df',       '0.005[GHz]',  'Frequency step');
model.param.set('lda_min',  'c_const/freq_max', 'Minimum wavelength');

fprintf('  13 个参数已定义\n');

%% ====================================================================
% 2. 组件与几何 (完全匹配官方教程)
% ====================================================================
fprintf('[2/7] 构建几何...\n');

model.component.create('comp1', true);
comp = model.component('comp1');
comp.geom.create('geom1', 3);
comp.geom('geom1').lengthUnit('mm');
comp.mesh.create('mesh1');

% 基板
comp.geom('geom1').create('blk1', 'Block');
comp.geom('geom1').feature('blk1').label('Substrate');
comp.geom('geom1').feature('blk1').set('size', {'w_sub','l_sub','d'});
comp.geom('geom1').feature('blk1').set('base', 'center');

% 贴片 (与基板同层, z中心=0)
comp.geom('geom1').create('blk2', 'Block');
comp.geom('geom1').feature('blk2').label('Patch');
comp.geom('geom1').feature('blk2').set('size', {'w_patch','l_patch','d'});
comp.geom('geom1').feature('blk2').set('base', 'center');

% 嵌入槽左臂
comp.geom('geom1').create('blk3', 'Block');
comp.geom('geom1').feature('blk3').label('Stub');
comp.geom('geom1').feature('blk3').set('size', {'w_stub','l_stub','d'});
comp.geom('geom1').feature('blk3').set('base', 'center');
comp.geom('geom1').feature('blk3').set('pos', ...
    {'w_stub/2+w_line/2', 'l_stub/2-l_patch/2', '0'});

% 嵌入槽右臂 (Copy)
comp.geom('geom1').create('copy1', 'Copy');
comp.geom('geom1').feature('copy1').label('Copy 1');
comp.geom('geom1').feature('copy1').set('displx', '-w_stub-w_line');
comp.geom('geom1').feature('copy1').selection('input').set({'blk3'});

% 贴片减去嵌入槽
comp.geom('geom1').create('dif1', 'Difference');
comp.geom('geom1').feature('dif1').label('Difference 1');
comp.geom('geom1').feature('dif1').selection('input').set({'blk2'});
comp.geom('geom1').feature('dif1').selection('input2').set({'blk3','copy1'});

% 空气球 + PML 层
comp.geom('geom1').create('sph1', 'Sphere');
comp.geom('geom1').feature('sph1').label('Sphere 1');
comp.geom('geom1').feature('sph1').set('r', 'l_sub');
comp.geom('geom1').feature('sph1').set('layername', {'Layer 1'});
comp.geom('geom1').feature('sph1').setIndex('layer', 'l_sub/5', 0);

comp.geom('geom1').run();

nd = comp.geom('geom1').getNDomains();
nb = comp.geom('geom1').getNBoundaries();
fprintf('  域=%d, 边界=%d\n', nd, nb);

%% ====================================================================
% 3. 选择集 (Explicit + 硬编码 — 来自官方教程)
% ====================================================================
fprintf('[3/7] 创建选择集...\n');

% sel1: 集总端口边界
comp.selection.create('sel1', 'Explicit');
comp.selection('sel1').geom('geom1', 2);
comp.selection('sel1').set([26]);
comp.selection('sel1').label('Lumped Port');

% sel2: 基板域
comp.selection.create('sel2', 'Explicit');
comp.selection('sel2').set([6 7]);
comp.selection('sel2').label('Substrate');

% sel3: PML 域
comp.selection.create('sel3', 'Explicit');
comp.selection('sel3').set([1 2 3 4 8 9 10 11]);
comp.selection('sel3').label('PML');

% sel4: 空气域
comp.selection.create('sel4', 'Explicit');
comp.selection('sel4').set([5]);
comp.selection('sel4').label('Air');

fprintf('  sel1=边界[26], sel2=域[6,7], sel3=域[1:4,8:11], sel4=域[5]\n');

%% ====================================================================
% 4. 物理场
% ====================================================================
fprintf('[4/7] 设置物理场...\n');

comp.physics.create('emw', 'ElectromagneticWaves', 'geom1');
comp.physics('emw').label('电磁波，频域');

% PEC: 贴片表面 + 接地板
comp.physics('emw').create('pec2', 'PerfectElectricConductor', 2);
comp.physics('emw').feature('pec2').label('PEC');
comp.physics('emw').feature('pec2').selection.set([15 20 21]);

% 集总端口
comp.physics('emw').create('lport1', 'LumpedPort', 2);
comp.physics('emw').feature('lport1').label('集总端口');
comp.physics('emw').feature('lport1').selection.named('sel1');

% 远场域 (必须在均匀材料域)
comp.physics('emw').create('ffd1', 'FarFieldDomain', 3);
comp.physics('emw').feature('ffd1').label('远场域');
comp.physics('emw').feature('ffd1').selection.named('sel4');

% PML
comp.coordSystem.create('pml1', 'PML');
comp.coordSystem('pml1').label('完美匹配层');
comp.coordSystem('pml1').selection.named('sel3');
comp.coordSystem('pml1').set('ScalingType', 'Spherical');

fprintf('  PEC=[15,20,21], Port=sel1, FarField=sel4, PML=sel3\n');

%% ====================================================================
% 5. 材料
% ====================================================================
fprintf('[5/7] 设置材料...\n');

% Air (域5)
comp.material.create('mat1', 'Common');
comp.material('mat1').label('Air');
comp.material('mat1').propertyGroup('def')...
    .set('relpermittivity', {'1','0','0','0','1','0','0','0','1'});
comp.material('mat1').propertyGroup('def')...
    .set('relpermeability', {'1','0','0','0','1','0','0','0','1'});
comp.material('mat1').propertyGroup('def')...
    .set('electricconductivity', {'0[S/m]','0','0','0','0[S/m]','0','0','0','0[S/m]'});
% Air 需要覆盖所有非基板域: PML域(sel3) + 空气域(sel4)
comp.selection.create('sel_air_all', 'Union');
comp.selection('sel_air_all').label('所有空气域');
comp.selection('sel_air_all').set('input', {'sel3','sel4'});
comp.material('mat1').selection.named('sel_air_all');

% 基板 (域6,7)
comp.material.create('mat2', 'Common');
comp.material('mat2').label('基板 (RO4350B)');
comp.material('mat2').propertyGroup('def')...
    .set('relpermittivity', {'epsr_sub','0','0','0','epsr_sub','0','0','0','epsr_sub'});
comp.material('mat2').propertyGroup('def')...
    .set('relpermeability', {'1','0','0','0','1','0','0','0','1'});
comp.material('mat2').propertyGroup('def')...
    .set('electricconductivity', {'0[S/m]','0','0','0','0[S/m]','0','0','0','0[S/m]'});
comp.material('mat2').selection.named('sel2');

fprintf('  Air→sel4, 基板(epsr_sub=3.38)→sel2\n');

%% ====================================================================
% 6. 网格
% ====================================================================
fprintf('[6/7] 构建网格...\n');
comp.mesh('mesh1').create('ftet1', 'FreeTet');
comp.mesh('mesh1').create('size1', 'Size');
comp.mesh('mesh1').feature('size1').set('hauto', 4);
comp.mesh('mesh1').run();
fprintf('  自由四面体网格 (auto=4)\n');

%% ====================================================================
% 7. 求解 + 结果绘图
% ====================================================================
fprintf('[7/7] 设置求解与结果...\n');

model.study.create('std1');
model.study('std1').label('频域求解');
model.study('std1').create('freq', 'Frequency');
model.study('std1').feature('freq').set('plist', 'range(freq_min,df,freq_max)');

model.sol.create('sol1');
model.sol('sol1').attach('std1');
model.sol('sol1').createAutoSequence('std1');

% S参数表
model.result.table.create('tbl1', 'Table');
model.result.table('tbl1').label('S参数表');

% S11 一维图
model.result.create('pg_S11', 'PlotGroup1D');
model.result('pg_S11').label('S11 (dB)');
model.result('pg_S11').set('xlabel', '频率 (GHz)');
model.result('pg_S11').set('ylabel', 'S11 (dB)');
model.result('pg_S11').create('glob1', 'Global');
model.result('pg_S11').feature('glob1').set('expr', {'emw.S11dB'});

% 电场3D多切面
model.result.create('pg_E', 'PlotGroup3D');
model.result('pg_E').label('电场模');
model.result('pg_E').create('mslc1', 'Multislice');
model.result('pg_E').feature('mslc1').set('expr', 'emw.normE');
model.result('pg_E').feature('mslc1').set('resolution', 'normal');

% 2D远场增益
model.result.create('pg_far2D', 'PolarGroup');
model.result('pg_far2D').label('2D远场增益');
model.result('pg_far2D').create('rp1', 'RadiationPattern');
model.result('pg_far2D').feature('rp1').set('expr', 'emw.normEfar');

%% ====================================================================
% 保存
% ====================================================================
mph_path = 'L:\COMSOL_prj\script_control_prg\GUI\test4.mph';
model.save(mph_path);

fprintf('\n============================================\n');
fprintf('  ✅ test4.mph 已保存\n');
fprintf('  %s\n', mph_path);
fprintf('============================================\n');
fprintf('\n使用方法:\n');
fprintf('  model = mphload(''test4_v7.mph'');\n');
fprintf('  model.study(''std1'').run();                    %% 求解\n');
fprintf('  s11 = mphglobal(model,''emw.S11dB'');           %% 取S11\n');
fprintf('\n参数扫描:\n');
fprintf('  model.param.set(''l_patch'',''48[mm]'');       %% 改贴片长度\n');
fprintf('  model.param.set(''epsr_sub'',''4.0'');          %% 改基板介电常数\n');
fprintf('  model.study(''std1'').run();                    %% 重新求解\n');
