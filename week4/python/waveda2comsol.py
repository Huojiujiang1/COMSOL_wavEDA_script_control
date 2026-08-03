#!/usr/bin/env python3
"""waveda2comsol — WavEDA .tsp -> COMSOL .mph v5"""
import os, sys
from datetime import datetime
import mph
from tsp_parser import parse_tsp

def _jstr(lst):
    from jpype import JArray, JString
    return JArray(JString)([str(x) for x in lst])

def main():
    print('='*40); print('  WavEDA -> COMSOL v5'); print('='*40)
    tf = sys.argv[1] if len(sys.argv) > 1 else input('TSP file: ').strip().strip('"')
    if not tf or not os.path.isfile(tf): print(f'Error: {tf}'); return
    print(f'Input: {tf}')
    data = parse_tsp(tf)
    print(f'Type: {data.project_type} | Sub: {data.project_sub_type}')
    print(f'Vars: {len(data.vars)} Mats: {len(data.materials)} Freq: {len(data.freq)} Ports: {len(data.ports)}')
    m = build(data)
    od = os.path.dirname(tf)
    mp = os.path.join(od, f'{data.name}_COMSOL_{datetime.now().strftime("%Y%m%d_%H%M%S")}.mph')
    m.save(mp)
    try: m.java.modelNode().getClient().remove(m.java)
    except: pass
    print(f'\n[OK] {mp}')

def build(data):
    c = mph.Client(cores=1); m = c.create('Model')
    m.java.label(data.name)
    m.java.component().create('comp1', True)
    comp = m.java.component('comp1')
    lu, fu = data.units.get('length','mm'), data.units.get('freq','GHz')
    st, pt = data.project_sub_type, data.project_type
    need_ec = 'Electric-Current' in st
    need_ela = 'Elastic' in (st or pt)
    need_piezo = 'Piezo' in (st or pt) or 'Electrostatics' in st
    need_em = ('EM' in pt) and not (need_ec or need_ela or need_piezo) and 'Electric-Current' not in st
    # HT: Thermal in sub-type + materials support it, but NOT for piezo models
    need_ht = ('Thermal' in (st or pt)) and any(m.has_thermal for m in data.materials) and not need_piezo
    created = []

    for name, val in data.vars.items():
        unit = fu if any(k in name.lower() for k in ['freq','frequency']) else lu
        m.parameter(name, f'{val:.4g}[{unit}]')

    comp.geom().create('geom1',3); comp.geom('geom1').lengthUnit(lu)
    if data.has_stp:
        try:
            imp = comp.geom('geom1').create('imp1','Import')
            imp.set('type','cad'); imp.set('filename',data.stp_file); imp.importData()
            # Try Form Union first, fall back to Form Assembly
            try:
                comp.geom('geom1').run()
            except Exception:
                try:
                    comp.geom('geom1').feature('fin').set('action','assembly')
                    comp.geom('geom1').run()
                    print('  Geom: Form Assembly (STP union failed)')
                except Exception:
                    raise
            print(f'  Geom: STP -> {comp.geom("geom1").getNDomains()}d, {comp.geom("geom1").getNBoundaries()}b')
        except Exception as e:
            print(f'  Geom: STP import failed ({e})')
    else:
        print('  Geom: empty (no STP)')

    for i, mat in enumerate(data.materials):
        cmat = comp.material().create(f'mat{i+1}','Common'); cmat.label(mat.name)
        # Piezo property groups (needed BEFORE def for piezo models)
        if need_piezo and not 'air' in mat.name.lower():
            try: cmat.propertyGroup().create('StrainCharge','StrainCharge','Strain-charge form')
            except: pass
        # Enu BEFORE def (ref .m pattern) — based on data availability
        if mat.young > 0:
            try: cmat.propertyGroup().create('Enu','Enu',"Young's modulus and Poisson's ratio")
            except: pass
        # EM — based on data (not just module flag)
        eps_s = str(mat.epsr); sig_s = f'{mat.sigma}[S/m]'
        cmat.propertyGroup('def').set('relpermittivity', _jstr([eps_s,'0','0','0',eps_s,'0','0','0',eps_s]))
        cmat.propertyGroup('def').set('relpermeability', _jstr(['1','0','0','0','1','0','0','0','1']))
        cmat.propertyGroup('def').set('electricconductivity', _jstr([sig_s,'0','0','0',sig_s,'0','0','0',sig_s]))
        # Thermal — based on data
        if mat.kappa > 0:
            k = f'{mat.kappa}[W/(m*K)]'
            try: cmat.propertyGroup('def').set('thermalconductivity', _jstr([k,'0','0','0',k,'0','0','0',k]))
            except: pass
        if mat.cp > 0:
            try: cmat.propertyGroup('def').set('heatcapacity', f'{mat.cp}[J/(kg*K)]')
            except: pass
        # Density
        if mat.rho > 0:
            try: cmat.propertyGroup('def').set('density', f'{mat.rho}[kg/m^3]')
            except: pass
        # Elastic
        if mat.young > 0:
            try:
                cmat.propertyGroup('Enu').set('E', f'{mat.young}[Pa]')
                cmat.propertyGroup('Enu').set('nu', str(mat.poisson))
            except: pass
    print(f'  Mats: {len(data.materials)}')

    # Physics (ref order: es->ec->ht->emw->solid)
    if need_piezo:
        try: comp.physics().create('es','Electrostatics','geom1'); created.append('es')
        except: pass
        try: comp.physics('es').create('ccnp1','ChargeConservationPiezo',3)
        except: pass
    if need_ec:
        try: comp.physics().create('ec','ConductiveMedia','geom1'); created.append('ec')
        except: pass
        try: comp.physics('ec').create('cucn1','CurrentConservationFluid',3)
        except: pass
    if need_ht:
        try: comp.physics().create('ht','HeatTransfer','geom1'); created.append('ht'); print('  HT: OK')
        except Exception as e:
            try: comp.physics().create('ht2','HeatTransfer','geom1'); created.append('ht'); print('  HT: OK (ht2)')
            except Exception as e2: print(f'  [!] HT: {e2}')
    if need_em:
        try: comp.physics().create('emw','ElectromagneticWaves','geom1'); created.append('emw')
        except: pass
        for i in range(len(data.ports)):
            try: comp.physics('emw').create(f'lport{i+1}','LumpedPort',2)
            except: pass
    if need_ela or need_piezo:
        try: comp.physics().create('solid','SolidMechanics','geom1'); created.append('solid')
        except: pass
        if need_piezo:
            try: comp.physics('solid').create('pzm1','PiezoelectricMaterialModel',3)
            except: pass
    print(f'  Physics: {",".join(created)}')

    if 'ec' in created and 'ht' in created:
        try: comp.multiphysics().create('emh1','ElectromagneticHeating',3)
        except: pass
    if 'ht' in created and 'solid' in created:
        try: comp.multiphysics().create('te1','ThermalExpansion',3)
        except: pass
    if 'es' in created and 'solid' in created:
        try: comp.multiphysics().create('pze1','PiezoelectricEffect',3); print('  Coupling: Piezo')
        except: pass

    try:
        comp.mesh().create('mesh1'); comp.mesh('mesh1').create('ftet1','FreeTet')
        comp.mesh('mesh1').create('size1','Size').set('hauto','4'); comp.mesh('mesh1').run()
    except: pass

    std = m.java.study().create('std1')
    if data.freq:
        try: std.create('freq','Frequency').set('plist', f'range({data.freq[0].start:.4g}[{fu}],{data.freq[0].step:.4g}[{fu}],{data.freq[0].stop:.4g}[{fu}])')
        except: std.create('stat','Stationary')
    else: std.create('stat','Stationary')

    try:
        m.java.result().table().create('tbl1','Table')
        if 'emw' in created and data.ports:
            pg = m.java.result().create('pg_S11','PlotGroup1D'); pg.label('S params')
            n = min(len(data.ports),2)
            pg.create('glob1','Global').set('expr', _jstr([f'emw.S{i+1}{i+1}dB' for i in range(n)]))
    except: pass
    return m

if __name__ == '__main__': main()
