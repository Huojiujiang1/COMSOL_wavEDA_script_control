function out = model
%
% parameter_sweep.m
%
% Model exported on Jul 15 2026, 17:38 by COMSOL 6.4.0.293.

import com.comsol.model.*
import com.comsol.model.util.*

model = ModelUtil.create('Model');

model.modelPath('L:\COMSOL_prj\script_control_prg\my_test');

model.label('test4_v8.mph');

model.param.set('d', '60[mil]', 'Substrate thickness');
model.param.set('w_line', '3.2[mm]', '50 ohm line width');
model.param.set('w_patch', '53[mm]', 'Patch width');
model.param.set('l_patch', '52[mm]', 'Patch length');
model.param.set('w_stub', '7[mm]', 'Tuning stub width');
model.param.set('l_stub', '15.5[mm]', 'Tuning stub length');
model.param.set('w_sub', '100[mm]', 'Substrate width');
model.param.set('l_sub', '100[mm]', 'Substrate length');
model.param.set('epsr_sub', '3.38', 'Substrate permittivity');
model.param.set('freq_min', '1.4[GHz]', 'Minimum frequency');
model.param.set('freq_max', '1.7[GHz]', 'Maximum frequency');
model.param.set('df', '0.05[GHz]', 'Frequency step');
model.param.set('lda_min', 'c_const/freq_max', 'Minimum wavelength');

model.component.create('comp1', true);

model.component('comp1').geom.create('geom1', 3);

model.result.table.create('tbl1', 'Table');
model.result.table.create('tbl2', 'Table');

model.component('comp1').mesh.create('mesh1');

model.component('comp1').geom('geom1').lengthUnit('mm');
model.component('comp1').geom('geom1').geomRep('cadps');
model.component('comp1').geom('geom1').designBooleans(true);
model.component('comp1').geom('geom1').create('blk1', 'Block');
model.component('comp1').geom('geom1').feature('blk1').label('Substrate');
model.component('comp1').geom('geom1').feature('blk1').set('size', {'w_sub' 'l_sub' 'd'});
model.component('comp1').geom('geom1').feature('blk1').set('base', 'center');
model.component('comp1').geom('geom1').create('blk2', 'Block');
model.component('comp1').geom('geom1').feature('blk2').label('Patch');
model.component('comp1').geom('geom1').feature('blk2').set('size', {'w_patch' 'l_patch' 'd'});
model.component('comp1').geom('geom1').feature('blk2').set('base', 'center');
model.component('comp1').geom('geom1').create('blk3', 'Block');
model.component('comp1').geom('geom1').feature('blk3').label('Stub');
model.component('comp1').geom('geom1').feature('blk3').set('size', {'w_stub' 'l_stub' 'd'});
model.component('comp1').geom('geom1').feature('blk3').set('base', 'center');
model.component('comp1').geom('geom1').feature('blk3').set('pos', {'w_stub/2+w_line/2' 'l_stub/2-l_patch/2' '0'});
model.component('comp1').geom('geom1').create('copy1', 'Copy');
model.component('comp1').geom('geom1').feature('copy1').label('Copy 1');
model.component('comp1').geom('geom1').feature('copy1').set('displx', '-w_stub-w_line');
model.component('comp1').geom('geom1').feature('copy1').selection('input').set({'blk3'});
model.component('comp1').geom('geom1').create('dif1', 'Difference');
model.component('comp1').geom('geom1').feature('dif1').label('Difference 1');
model.component('comp1').geom('geom1').feature('dif1').selection('input').set({'blk2'});
model.component('comp1').geom('geom1').feature('dif1').selection('input2').set({'blk3' 'copy1'});
model.component('comp1').geom('geom1').create('sph1', 'Sphere');
model.component('comp1').geom('geom1').feature('sph1').label('Sphere 1');
model.component('comp1').geom('geom1').feature('sph1').set('r', 'l_sub');
model.component('comp1').geom('geom1').feature('sph1').set('layername', {'Layer 1'});
model.component('comp1').geom('geom1').feature('sph1').setIndex('layer', 'l_sub/5', 0);
model.component('comp1').geom('geom1').run;

model.component('comp1').selection.create('sel1', 'Explicit');
model.component('comp1').selection('sel1').geom('geom1', 2);
model.component('comp1').selection('sel1').set([26]);
model.component('comp1').selection.create('sel2', 'Explicit');
model.component('comp1').selection('sel2').set([6 7]);
model.component('comp1').selection.create('sel3', 'Explicit');
model.component('comp1').selection('sel3').set([1 2 3 4 8 9 10 11]);
model.component('comp1').selection.create('sel4', 'Explicit');
model.component('comp1').selection('sel4').set([5]);
model.component('comp1').selection.create('sel_air_all', 'Union');
model.component('comp1').selection('sel1').label('Lumped Port');
model.component('comp1').selection('sel2').label('Substrate');
model.component('comp1').selection('sel3').label('PML');
model.component('comp1').selection('sel4').label('Air');
model.component('comp1').selection('sel_air_all').label([native2unicode(hex2dec({'62' '40'}), 'unicode')  native2unicode(hex2dec({'67' '09'}), 'unicode')  native2unicode(hex2dec({'7a' '7a'}), 'unicode')  native2unicode(hex2dec({'6c' '14'}), 'unicode')  native2unicode(hex2dec({'57' 'df'}), 'unicode') ]);
model.component('comp1').selection('sel_air_all').set('input', {'sel3' 'sel4'});

model.component('comp1').view.create('view2', 'geom1');

model.component('comp1').material.create('mat1', 'Common');
model.component('comp1').material.create('mat2', 'Common');
model.component('comp1').material('mat1').selection.named('sel_air_all');
model.component('comp1').material('mat2').selection.named('sel2');

model.component('comp1').coordSystem.create('pml1', 'PML');
model.component('comp1').coordSystem('pml1').selection.named('sel3');

model.component('comp1').physics.create('emw', 'ElectromagneticWaves', 'geom1');
model.component('comp1').physics('emw').create('pec2', 'PerfectElectricConductor', 2);
model.component('comp1').physics('emw').feature('pec2').selection.set([15 20 21]);
model.component('comp1').physics('emw').create('lport1', 'LumpedPort', 2);
model.component('comp1').physics('emw').feature('lport1').selection.named('sel1');
model.component('comp1').physics('emw').create('ffd1', 'FarFieldDomain', 3);
model.component('comp1').physics('emw').feature('ffd1').selection.named('sel4');
model.component('comp1').physics('emw').feature('ffd1').feature('ffc1').selection.set([5 6 7 8 30 31 36 41]);

model.component('comp1').mesh('mesh1').create('ftet1', 'FreeTet');
model.component('comp1').mesh('mesh1').create('size1', 'Size');

model.result.table('tbl1').label(['S' native2unicode(hex2dec({'53' 'c2'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode')  native2unicode(hex2dec({'88' '68'}), 'unicode') ]);
model.result.table('tbl2').label([native2unicode(hex2dec({'63' 'a2'}), 'unicode')  native2unicode(hex2dec({'94' '88'}), 'unicode')  native2unicode(hex2dec({'88' '68'}), 'unicode') ' 2']);

model.component('comp1').view('view2').set('environmentmap', 'Indoor');

model.component('comp1').material('mat1').label('Air');
model.component('comp1').material('mat1').propertyGroup('def').set('relpermittivity', {'1' '0' '0' '0' '1' '0' '0' '0' '1'});
model.component('comp1').material('mat1').propertyGroup('def').set('relpermeability', {'1' '0' '0' '0' '1' '0' '0' '0' '1'});
model.component('comp1').material('mat1').propertyGroup('def').set('electricconductivity', {'0[S/m]' '0' '0' '0' '0[S/m]' '0' '0' '0' '0[S/m]'});
model.component('comp1').material('mat2').label([native2unicode(hex2dec({'57' 'fa'}), 'unicode')  native2unicode(hex2dec({'67' '7f'}), 'unicode') ' (RO4350B)']);
model.component('comp1').material('mat2').propertyGroup('def').set('relpermittivity', {'epsr_sub' '0' '0' '0' 'epsr_sub' '0' '0' '0' 'epsr_sub'});
model.component('comp1').material('mat2').propertyGroup('def').set('relpermeability', {'1' '0' '0' '0' '1' '0' '0' '0' '1'});
model.component('comp1').material('mat2').propertyGroup('def').set('electricconductivity', {'0[S/m]' '0' '0' '0' '0[S/m]' '0' '0' '0' '0[S/m]'});

model.component('comp1').cpl.remove('ffc11');
model.component('comp1').cpl.remove('ffc1_ave1');
model.component('comp1').cpl.remove('ffc1_max1');

model.component('comp1').coordSystem('pml1').label([native2unicode(hex2dec({'5b' '8c'}), 'unicode')  native2unicode(hex2dec({'7f' '8e'}), 'unicode')  native2unicode(hex2dec({'53' '39'}), 'unicode')  native2unicode(hex2dec({'91' '4d'}), 'unicode')  native2unicode(hex2dec({'5c' '42'}), 'unicode') ]);
model.component('comp1').coordSystem('pml1').set('ScalingType', 'Spherical');

model.component('comp1').physics('emw').feature('pec2').label('PEC');
model.component('comp1').physics('emw').feature('lport1').label([native2unicode(hex2dec({'96' 'c6'}), 'unicode')  native2unicode(hex2dec({'60' '3b'}), 'unicode')  native2unicode(hex2dec({'7a' 'ef'}), 'unicode')  native2unicode(hex2dec({'53' 'e3'}), 'unicode') ]);
model.component('comp1').physics('emw').feature('ffd1').label([native2unicode(hex2dec({'8f' 'dc'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode')  native2unicode(hex2dec({'57' 'df'}), 'unicode') ]);

model.component('comp1').mesh('mesh1').feature('size1').set('hauto', 4);
model.component('comp1').mesh('mesh1').run;

model.study.create('std1');
model.study('std1').create('param', 'Parametric');
model.study('std1').create('param2', 'Parametric');
model.study('std1').create('freq', 'Frequency');

model.sol.create('sol1');
model.sol('sol1').attach('std1');
model.sol.create('sol2');
model.sol('sol2').study('std1');
model.sol('sol2').label([native2unicode(hex2dec({'53' 'c2'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode')  native2unicode(hex2dec({'53' '16'}), 'unicode')  native2unicode(hex2dec({'89' 'e3'}), 'unicode') ' 1']);

model.result.dataset.create('dset3', 'Solution');
model.result.dataset('dset3').set('probetag', 'emw_lport1_probe');
model.result.numerical.create('gev1', 'EvalGlobal');
model.result.numerical('gev1').set('data', 'dset3');
model.result.numerical('gev1').set('probetag', 'emw_lport1_probe');
model.result.create('pg_S11', 'PlotGroup1D');
model.result.create('pg_E', 'PlotGroup3D');
model.result.create('pg_far2D', 'PolarGroup');
model.result.create('pg1', 'PlotGroup1D');
model.result.create('pg2', 'PlotGroup3D');
model.result.create('pg3', 'PlotGroup1D');
model.result.create('pg4', 'SmithGroup');
model.result.create('pg5', 'PlotGroup3D');
model.result.create('pg6', 'PolarGroup');
model.result.create('pg7', 'PlotGroup3D');
model.result('pg_S11').create('glob1', 'Global');
model.result('pg_S11').feature('glob1').set('expr', {'emw.S11dB'});
model.result('pg_E').create('mslc1', 'Multislice');
model.result('pg_far2D').create('rp1', 'RadiationPattern');
model.result('pg_far2D').feature('rp1').set('expr', 'emw.normEfar');
model.result('pg1').set('probetag', 'window1_default');
model.result('pg1').create('tblp1', 'Table');
model.result('pg1').feature('tblp1').set('probetag', 'emw_lport1_probe');
model.result('pg2').set('data', 'dset2');
model.result('pg2').selection.geom('geom1', 3);
model.result('pg2').selection.set([5 6 7]);
model.result('pg2').create('mslc1', 'Multislice');
model.result('pg3').set('data', 'dset2');
model.result('pg3').create('glob1', 'Global');
model.result('pg3').feature('glob1').set('expr', {'emw.S11dB'});
model.result('pg4').set('data', 'dset2');
model.result('pg4').create('rgr1', 'ReflectionGraph');
model.result('pg4').feature('rgr1').create('col1', 'Color');
model.result('pg4').feature('rgr1').feature('col1').set('expr', 'emw.freq/1e9');
model.result('pg5').set('data', 'dset2');
model.result('pg5').selection.geom('geom1', 3);
model.result('pg5').selection.set([5 6 7]);
model.result('pg5').create('surf1', 'Surface');
model.result('pg5').create('mslc1', 'Multislice');
model.result('pg5').create('surf2', 'Surface');
model.result('pg5').feature('surf1').set('expr', '1');
model.result('pg5').feature('surf1').create('sel1', 'Selection');
model.result('pg5').feature('surf1').create('mtrl1', 'MaterialAppearance');
model.result('pg5').feature('surf1').feature('sel1').selection.set([15 20 21]);
model.result('pg5').feature('mslc1').create('sel1', 'Selection');
model.result('pg5').feature('mslc1').create('tran1', 'Transparency');
model.result('pg5').feature('mslc1').feature('sel1').selection.set([5]);
model.result('pg5').feature('surf2').create('sel1', 'Selection');
model.result('pg5').feature('surf2').create('tran1', 'Transparency');
model.result('pg5').feature('surf2').feature('sel1').selection.set([13 14 16 17 18 19 22 23 24 25 26 43 44 45 46 47 48]);
model.result('pg6').set('data', 'dset2');
model.result('pg6').create('rp1', 'RadiationPattern');
model.result('pg6').feature('rp1').set('expr', 'root.comp1.emw.normEfar');
model.result('pg6').feature('rp1').create('exp1', 'Export');
model.result('pg6').feature('rp1').feature('exp1').set('expr', {'comp1.emw.theta' 'comp1.emw.phi'});
model.result('pg7').set('data', 'dset2');
model.result('pg7').create('rp1', 'RadiationPattern');
model.result('pg7').feature('rp1').set('expr', 'comp1.emw.rGaindBEfar');
model.result('pg7').feature('rp1').create('exp1', 'Export');
model.result('pg7').feature('rp1').feature('exp1').set('expr', {'comp1.emw.theta' 'comp1.emw.phi'});

model.component('comp1').probe('emw_lport1_probe').genResult([]);

model.study('std1').label([native2unicode(hex2dec({'98' '91'}), 'unicode')  native2unicode(hex2dec({'57' 'df'}), 'unicode')  native2unicode(hex2dec({'6c' '42'}), 'unicode')  native2unicode(hex2dec({'89' 'e3'}), 'unicode') ]);
model.study('std1').feature('param2').set('pname', {'epsr_sub'});
model.study('std1').feature('param2').set('plistarr', {'range(3.3,0.08,3.46)'});
model.study('std1').feature('param2').set('punit', {''});
model.study('std1').feature('param').set('pname', {'l_patch'});
model.study('std1').feature('param').set('plistarr', {'range(51,1,53)'});
model.study('std1').feature('param').set('punit', {'mm'});
model.study('std1').feature('freq').set('plist', 'range(freq_min,df,freq_max)');
model.study('std1').createAutoSequences('jobs');

model.batch('p1').feature('so1').set('psol', 'sol2');

model.sol('sol1').createAutoSequence('std1');

model.study('std1').runNoGen;

model.result.dataset('dset3').label([native2unicode(hex2dec({'63' 'a2'}), 'unicode')  native2unicode(hex2dec({'94' '88'}), 'unicode')  native2unicode(hex2dec({'89' 'e3'}), 'unicode') ' 3']);
model.result.numerical('gev1').set('table', 'tbl2');
model.result('pg_S11').label('S11 (dB)');
model.result('pg_S11').set('xlabel', [native2unicode(hex2dec({'98' '91'}), 'unicode')  native2unicode(hex2dec({'73' '87'}), 'unicode') ' (GHz)']);
model.result('pg_S11').set('xlabelactive', true);
model.result('pg_S11').set('ylabel', 'S11 (dB)');
model.result('pg_S11').set('ylabelactive', true);
model.result('pg_E').label([native2unicode(hex2dec({'75' '35'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode')  native2unicode(hex2dec({'6a' '21'}), 'unicode') ]);
model.result('pg_E').set('looplevel', [5]);
model.result('pg_E').feature('mslc1').set('resolution', 'normal');
model.result('pg_far2D').label(['2D' native2unicode(hex2dec({'8f' 'dc'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode')  native2unicode(hex2dec({'58' '9e'}), 'unicode')  native2unicode(hex2dec({'76' 'ca'}), 'unicode') ]);
model.result('pg1').label([native2unicode(hex2dec({'63' 'a2'}), 'unicode')  native2unicode(hex2dec({'94' '88'}), 'unicode')  native2unicode(hex2dec({'7e' 'd8'}), 'unicode')  native2unicode(hex2dec({'56' 'fe'}), 'unicode')  native2unicode(hex2dec({'7e' 'c4'}), 'unicode') ' 1']);
model.result('pg1').set('xlabel', 'freq (GHz)');
model.result('pg1').set('ylabel', 'S11 (dB)');
model.result('pg1').set('windowtitle', [native2unicode(hex2dec({'63' 'a2'}), 'unicode')  native2unicode(hex2dec({'94' '88'}), 'unicode')  native2unicode(hex2dec({'56' 'fe'}), 'unicode')  native2unicode(hex2dec({'20' '1c'}), 'unicode') '1' native2unicode(hex2dec({'20' '1d'}), 'unicode') ]);
model.result('pg1').set('xlabelactive', false);
model.result('pg1').set('ylabelactive', false);
model.result('pg1').feature('tblp1').label([native2unicode(hex2dec({'63' 'a2'}), 'unicode')  native2unicode(hex2dec({'94' '88'}), 'unicode')  native2unicode(hex2dec({'88' '68'}), 'unicode')  native2unicode(hex2dec({'56' 'fe'}), 'unicode') ' 1']);
model.result('pg1').feature('tblp1').set('table', 'tbl2');
model.result('pg1').feature('tblp1').set('plotcolumninput', 'manual');
model.result('pg1').feature('tblp1').set('legend', true);
model.result('pg1').feature.remove('tblp2');
model.result('pg2').label([native2unicode(hex2dec({'75' '35'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode') ' (emw)']);
model.result('pg2').set('applyselectiontodatasetedges', true);
model.result('pg2').set('showlegendsmaxmin', true);
model.result('pg2').feature('mslc1').set('resolution', 'normal');
model.result('pg3').label(['S ' native2unicode(hex2dec({'53' 'c2'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode') ' (emw)']);
model.result('pg3').set('looplevelinput', {'all' 'manual' 'manual'});
model.result('pg3').set('looplevel', {'1, 2, 3, 4, 5, 6, 7' '2' '2'});
model.result('pg3').set('xlabel', [native2unicode(hex2dec({'98' '91'}), 'unicode')  native2unicode(hex2dec({'73' '87'}), 'unicode') ' (GHz)']);
model.result('pg3').set('ylabel', ['S ' native2unicode(hex2dec({'53' 'c2'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode') ' (dB)']);
model.result('pg3').set('ylabelactive', true);
model.result('pg3').set('xlabelactive', false);
model.result('pg3').feature('glob1').set('titletype', 'none');
model.result('pg3').feature('glob1').set('xdatasolnumtype', 'all');
model.result('pg3').feature('glob1').set('xdata', 'expr');
model.result('pg3').feature('glob1').set('xdataexpr', 'freq');
model.result('pg3').feature('glob1').set('xdataunit', 'GHz');
model.result('pg3').feature('glob1').set('xdatadescr', [native2unicode(hex2dec({'98' '91'}), 'unicode')  native2unicode(hex2dec({'73' '87'}), 'unicode') ]);
model.result('pg4').label([native2unicode(hex2dec({'53' 'f2'}), 'unicode')  native2unicode(hex2dec({'5b' 'c6'}), 'unicode')  native2unicode(hex2dec({'65' 'af'}), 'unicode')  native2unicode(hex2dec({'56' 'fe'}), 'unicode') ' (emw)']);
model.result('pg4').feature('rgr1').set('titletype', 'manual');
model.result('pg4').feature('rgr1').set('title', [native2unicode(hex2dec({'53' 'cd'}), 'unicode')  native2unicode(hex2dec({'5c' '04'}), 'unicode')  native2unicode(hex2dec({'56' 'fe'}), 'unicode') ': S ' native2unicode(hex2dec({'53' 'c2'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode') ', ' native2unicode(hex2dec({'98' '9c'}), 'unicode')  native2unicode(hex2dec({'82' '72'}), 'unicode') ': ' native2unicode(hex2dec({'98' '91'}), 'unicode')  native2unicode(hex2dec({'73' '87'}), 'unicode') ' (GHz)']);
model.result('pg4').feature('rgr1').set('linemarker', 'point');
model.result('pg4').feature('rgr1').set('markerpos', 'datapoints');
model.result('pg4').feature('rgr1').feature('col1').set('colortable', 'Spectrum');
model.result('pg5').label([native2unicode(hex2dec({'75' '35'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode') ', ' native2unicode(hex2dec({'5b' 'f9'}), 'unicode')  native2unicode(hex2dec({'65' '70'}), 'unicode') ' (emw)']);
model.result('pg5').set('looplevel', [7 3 1]);
model.result('pg5').set('applyselectiontodatasetedges', true);
model.result('pg5').set('view', 'view2');
model.result('pg5').feature('surf1').set('resolution', 'normal');
model.result('pg5').feature('surf1').feature('mtrl1').set('appearance', 'custom');
model.result('pg5').feature('surf1').feature('mtrl1').set('family', 'chrome');
model.result('pg5').feature('mslc1').set('znumber', '0');
model.result('pg5').feature('mslc1').set('colortable', 'Prism');
model.result('pg5').feature('mslc1').set('colortabletype', 'discrete');
model.result('pg5').feature('mslc1').set('bandcount', 20);
model.result('pg5').feature('mslc1').set('colorscalemode', 'logarithmic');
model.result('pg5').feature('mslc1').set('resolution', 'normal');
model.result('pg5').feature('surf2').set('colortable', 'Dipole');
model.result('pg5').feature('surf2').set('colorscalemode', 'logarithmic');
model.result('pg5').feature('surf2').set('resolution', 'normal');
model.result('pg5').feature('surf2').feature('tran1').set('transparency', 0.7);
model.result('pg6').label([native2unicode(hex2dec({'4e' '8c'}), 'unicode')  native2unicode(hex2dec({'7e' 'f4'}), 'unicode')  native2unicode(hex2dec({'8f' 'dc'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode') ' (emw)']);
model.result('pg6').feature('rp1').set('phidisc', 180);
model.result('pg6').feature('rp1').set('legend', true);
model.result('pg7').label([native2unicode(hex2dec({'4e' '09'}), 'unicode')  native2unicode(hex2dec({'7e' 'f4'}), 'unicode')  native2unicode(hex2dec({'8f' 'dc'}), 'unicode')  native2unicode(hex2dec({'57' '3a'}), 'unicode')  native2unicode(hex2dec({'ff' '0c'}), 'unicode')  native2unicode(hex2dec({'58' '9e'}), 'unicode')  native2unicode(hex2dec({'76' 'ca'}), 'unicode') ' (emw)']);
model.result('pg7').set('looplevel', [7 3 1]);
model.result('pg7').set('showlegendsmaxmin', true);
model.result('pg7').feature('rp1').set('colorexpr', 'root.comp1.emw.normEfar');
model.result('pg7').feature('rp1').set('colordescr', 'root.comp1.emw.normEfar');
model.result('pg7').feature('rp1').set('thetadisc', 45);
model.result('pg7').feature('rp1').set('phidisc', 90);
model.result('pg7').feature('rp1').set('directivity', true);
model.result('pg7').feature('rp1').set('directivityexpr', 'root.comp1.emw.normEfar^2');
model.result('pg7').feature('rp1').set('useradiusascolor', true);

out = model;
