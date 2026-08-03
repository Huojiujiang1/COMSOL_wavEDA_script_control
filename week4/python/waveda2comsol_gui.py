#!/usr/bin/env python3
"""waveda2comsol GUI — WavEDA .tsp -> COMSOL .mph v5"""
import os, threading
from datetime import datetime
import tkinter as tk
from tkinter import ttk, filedialog, messagebox, scrolledtext
import mph
from tsp_parser import parse_tsp

def _jstr(lst):
    from jpype import JArray, JString
    return JArray(JString)([str(x) for x in lst])

class App:
    def __init__(self, root):
        self.root = root; self.running = False; self.client = None
        root.title('WavEDA -> COMSOL v5'); root.geometry('760x580')
        root.protocol('WM_DELETE_WINDOW', self._quit)
        self._ui()

    def _ui(self):
        f=ttk.LabelFrame(self.root,text='File',padding=8); f.pack(fill='x',padx=10,pady=(10,5))
        self.mode=tk.StringVar(value='single')
        ttk.Radiobutton(f,text='Single',variable=self.mode,value='single',command=lambda:self.fl.set('')).grid(row=0,column=0,sticky='w')
        ttk.Radiobutton(f,text='Batch',variable=self.mode,value='batch',command=lambda:self.fl.set('')).grid(row=0,column=1,sticky='w',padx=(15,0))
        self.fl=tk.StringVar(); ttk.Entry(f,textvariable=self.fl,width=82).grid(row=1,column=0,columnspan=2,pady=(6,2),sticky='ew')
        ttk.Button(f,text='Browse',command=self._browse).grid(row=2,column=0,sticky='w')

        f2=ttk.LabelFrame(self.root,text='Progress',padding=8); f2.pack(fill='x',padx=10,pady=5)
        self.pb=ttk.Progressbar(f2,length=720); self.pb.pack(fill='x')
        self.lp=ttk.Label(f2,text='Ready.'); self.lp.pack(anchor='w')

        f3=ttk.LabelFrame(self.root,text='Log',padding=8); f3.pack(fill='both',expand=True,padx=10,pady=5)
        self.log=scrolledtext.ScrolledText(f3,height=10,font=('Consolas',9),state='disabled'); self.log.pack(fill='both',expand=True)

        f4=ttk.Frame(self.root); f4.pack(fill='x',padx=10,pady=(5,10))
        self.btn=ttk.Button(f4,text='Start',command=self._start); self.btn.pack(side='left',padx=(0,8))
        ttk.Button(f4,text='Clear',command=lambda:(self.log.configure(state='normal'),self.log.delete('1.0','end'),self.log.configure(state='disabled'))).pack(side='left')
        self.bc=ttk.Button(f4,text='Cancel',command=lambda:setattr(self,'running',False),state='disabled'); self.bc.pack(side='left',padx=(8,0))
        ttk.Button(f4,text='Exit',command=self._quit).pack(side='right')

    def _log(self,m):
        self.log.configure(state='normal'); self.log.insert('end',f'[{datetime.now().strftime("%H:%M:%S")}] {m}\n'); self.log.see('end'); self.log.configure(state='disabled')

    def _browse(self):
        if self.mode.get()=='single':
            f=filedialog.askopenfilename(title='Select TSP',filetypes=[('TSP','*.tsp'),('All','*.*')])
            if f: self.fl.set(f)
        else:
            d=filedialog.askdirectory(title='Select folder')
            if d: self.fl.set(d)

    def _quit(self):
        self.running=False
        try: self.client=None
        except: pass
        self.root.destroy()

    def _start(self):
        if self.running: return
        p=self.fl.get().strip()
        if not p: messagebox.showwarning('','Select file/folder'); return
        if self.mode.get()=='single':
            if not os.path.isfile(p): messagebox.showerror('',f'Not found:\n{p}'); return
            files=[p]
        else:
            if not os.path.isdir(p): messagebox.showerror('',f'Not a folder:\n{p}'); return
            files=[os.path.join(r,f) for r,_,fs in os.walk(p) for f in fs if f.lower().endswith('.tsp')]
            if not files: messagebox.showinfo('','No .tsp found'); return
        self.running=True; self.btn.configure(state='disabled'); self.bc.configure(state='normal')
        self.pb['maximum']=len(files); self.pb['value']=0
        threading.Thread(target=self._run,args=(files,),daemon=True).start()

    def _run(self,files):
        total=len(files); ok=0; self._log(f'Start {total}')
        if self.client is None:
            try: self.client=mph.Client(cores=1); self._log(f'COMSOL {self.client.version}')
            except Exception as e: self._log(f'[ERR] {e}'); self.root.after(0,self._done,0,total); return
        for i,tsp in enumerate(files):
            if not self.running: self._log('[STOP]'); break
            nm=os.path.basename(tsp); self.root.after(0,self._upd,i,f'{i+1}/{total}: {nm}')
            try:
                data=parse_tsp(tsp)
                m=self.client.create('Model'); m.java.label(data.name)
                self._build(m,data)
                od=os.path.dirname(tsp); ts=datetime.now().strftime('%Y%m%d_%H%M%S')
                mp=os.path.join(od,f'{data.name}_COMSOL_{ts}.mph')
                m.save(mp); self._log(f'[OK] {nm}')
                try: self.client.remove(m.java)
                except: pass
                ok+=1
            except Exception as e: self._log(f'[FAIL] {nm}: {e}')
        self.root.after(0,self._done,ok,total)

    def _build(self,m,data):
        import mph
        m.java.component().create('comp1',True); comp=m.java.component('comp1')
        lu,fu=data.units.get('length','mm'),data.units.get('freq','GHz')
        st,pt=data.project_sub_type,data.project_type
        need_ec='Electric-Current' in st
        need_ela='Elastic' in (st or pt)
        need_piezo='Piezo' in (st or pt) or 'Electrostatics' in st
        need_em=('EM' in pt) and not (need_ec or need_ela or need_piezo) and 'Electric-Current' not in st
        need_ht=('Thermal' in (st or pt)) and any(m.has_thermal for m in data.materials) and not need_piezo
        created=[]

        for name,val in data.vars.items():
            unit=fu if any(k in name.lower() for k in ['freq','frequency']) else lu
            m.parameter(name,f'{val:.4g}[{unit}]')

        comp.geom().create('geom1',3); comp.geom('geom1').lengthUnit(lu)
        if data.has_stp:
            try:
                imp=comp.geom('geom1').create('imp1','Import')
                imp.set('type','cad'); imp.set('filename',data.stp_file)
                imp.importData()
                try: comp.geom('geom1').run()
                except:
                    try: comp.geom('geom1').feature('fin').set('action','formassembly'); comp.geom('geom1').run()
                    except: raise
                self._log(f'  Geom: {comp.geom("geom1").getNDomains()}d, {comp.geom("geom1").getNBoundaries()}b')
            except Exception as e: self._log(f'  STP import failed')
        else: self._log('  No STP')

        for i,mat in enumerate(data.materials):
            cmat=comp.material().create(f'mat{i+1}','Common'); cmat.label(mat.name)
            if need_piezo and 'air' not in mat.name.lower():
                try: cmat.propertyGroup().create('StrainCharge','StrainCharge','Strain-charge form')
                except: pass
            if mat.young>0:
                try: cmat.propertyGroup().create('Enu','Enu',"Young's modulus and Poisson's ratio")
                except: pass
            eps_s,sig_s=str(mat.epsr),f'{mat.sigma}[S/m]'
            cmat.propertyGroup('def').set('relpermittivity',_jstr([eps_s,'0','0','0',eps_s,'0','0','0',eps_s]))
            cmat.propertyGroup('def').set('relpermeability',_jstr(['1','0','0','0','1','0','0','0','1']))
            cmat.propertyGroup('def').set('electricconductivity',_jstr([sig_s,'0','0','0',sig_s,'0','0','0',sig_s]))
            if mat.kappa>0:
                k=f'{mat.kappa}[W/(m*K)]'
                try: cmat.propertyGroup('def').set('thermalconductivity',_jstr([k,'0','0','0',k,'0','0','0',k]))
                except: pass
            if mat.cp>0:
                try: cmat.propertyGroup('def').set('heatcapacity',f'{mat.cp}[J/(kg*K)]')
                except: pass
            if mat.rho>0:
                try: cmat.propertyGroup('def').set('density',f'{mat.rho}[kg/m^3]')
                except: pass
            if mat.young>0:
                try: cmat.propertyGroup('Enu').set('E',f'{mat.young}[Pa]'); cmat.propertyGroup('Enu').set('nu',str(mat.poisson))
                except: pass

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
            try: comp.physics().create('ht','HeatTransfer','geom1'); created.append('ht')
            except:
                try: comp.physics().create('ht2','HeatTransfer','geom1'); created.append('ht')
                except: pass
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
        self._log(f'  Physics: {",".join(created)}')

        if 'ec' in created and 'ht' in created:
            try: comp.multiphysics().create('emh1','ElectromagneticHeating',3)
            except: pass
        if 'ht' in created and 'solid' in created:
            try: comp.multiphysics().create('te1','ThermalExpansion',3)
            except: pass
        if 'es' in created and 'solid' in created:
            try: comp.multiphysics().create('pze1','PiezoelectricEffect',3); self._log('  Coupling: Piezo')
            except: pass

        try:
            comp.mesh().create('mesh1'); comp.mesh('mesh1').create('ftet1','FreeTet')
            comp.mesh('mesh1').create('size1','Size').set('hauto','4'); comp.mesh('mesh1').run()
        except: pass

        std=m.java.study().create('std1')
        if data.freq:
            try: std.create('freq','Frequency').set('plist',f'range({data.freq[0].start:.4g}[{fu}],{data.freq[0].step:.4g}[{fu}],{data.freq[0].stop:.4g}[{fu}])')
            except: std.create('stat','Stationary')
        else: std.create('stat','Stationary')

        try:
            m.java.result().table().create('tbl1','Table')
            if 'emw' in created and data.ports:
                pg=m.java.result().create('pg_S11','PlotGroup1D'); pg.label('S params')
                n=min(len(data.ports),2)
                pg.create('glob1','Global').set('expr',_jstr([f'emw.S{i+1}{i+1}dB' for i in range(n)]))
        except: pass

    def _upd(self,i,m): self.pb['value']=i; self.lp.configure(text=m)
    def _done(self,ok,total):
        self.running=False; self.pb['value']=0; self.pb.update()
        self.lp.configure(text=f'Done: {ok}/{total} — Ready.'); self._log(f'==== {ok}/{total} OK ====')
        self.btn.configure(state='normal'); self.bc.configure(state='disabled'); self.root.update_idletasks()

def main():
    root=tk.Tk(); App(root); root.mainloop()

if __name__=='__main__': main()
