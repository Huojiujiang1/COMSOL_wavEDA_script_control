#!/usr/bin/env python3
"""waveda2comsol GUI — WavEDA .tsp -> COMSOL .mph 批量迁移工具 (图形界面)"""
import os, sys, threading, time
from datetime import datetime
import tkinter as tk
from tkinter import ttk, filedialog, messagebox, scrolledtext
import mph
from tsp_parser import parse_tsp


class ConverterApp:
    def __init__(self, root):
        self.root = root
        root.title('WavEDA -> COMSOL 工程迁移工具 v3')
        root.geometry('720x520')
        root.resizable(True, True)
        self.running = False
        self.client = None
        self._build_ui()
        # 窗口关闭时清理 COMSOL 连接, 防止卡死
        root.protocol('WM_DELETE_WINDOW', self._on_close)

    def _build_ui(self):
        # ---- 顶部: 文件选择 ----
        frm_top = ttk.LabelFrame(self.root, text='文件选择', padding=10)
        frm_top.pack(fill='x', padx=12, pady=(12, 6))

        self.var_mode = tk.StringVar(value='single')
        ttk.Radiobutton(frm_top, text='单个文件', variable=self.var_mode,
                        value='single', command=self._on_mode_change).grid(row=0, column=0, sticky='w')
        ttk.Radiobutton(frm_top, text='批量转换 (整个文件夹)', variable=self.var_mode,
                        value='batch', command=self._on_mode_change).grid(row=0, column=1, sticky='w', padx=(20, 0))

        self.file_list = tk.StringVar()
        ttk.Entry(frm_top, textvariable=self.file_list, width=75).grid(row=1, column=0, columnspan=2, pady=(8, 2), sticky='ew')
        self.btn_browse = ttk.Button(frm_top, text='浏览...', command=self._browse)
        self.btn_browse.grid(row=2, column=0, sticky='w', pady=(2, 0))

        # ---- 中间: 进度 ----
        frm_mid = ttk.LabelFrame(self.root, text='转换进度', padding=10)
        frm_mid.pack(fill='x', padx=12, pady=6)

        self.progress = ttk.Progressbar(frm_mid, mode='determinate', length=680)
        self.progress.pack(fill='x')
        self.lbl_progress = ttk.Label(frm_mid, text='就绪, 等待开始...')
        self.lbl_progress.pack(anchor='w', pady=(4, 0))

        # ---- 底部: 日志 ----
        frm_bot = ttk.LabelFrame(self.root, text='日志', padding=10)
        frm_bot.pack(fill='both', expand=True, padx=12, pady=6)

        self.log_area = scrolledtext.ScrolledText(frm_bot, height=10, font=('Consolas', 9), state='disabled')
        self.log_area.pack(fill='both', expand=True)

        # ---- 按钮 ----
        frm_btn = ttk.Frame(self.root)
        frm_btn.pack(fill='x', padx=12, pady=(6, 12))

        self.btn_start = ttk.Button(frm_btn, text='开始转换', command=self._start)
        self.btn_start.pack(side='left', padx=(0, 10))
        ttk.Button(frm_btn, text='清空日志', command=self._clear_log).pack(side='left')
        self.btn_cancel = ttk.Button(frm_btn, text='取消', command=self._cancel, state='disabled')
        self.btn_cancel.pack(side='left', padx=(10, 0))
        ttk.Button(frm_btn, text='退出', command=self._on_close).pack(side='right')

    def _log(self, msg):
        self.log_area.configure(state='normal')
        ts = datetime.now().strftime('%H:%M:%S')
        self.log_area.insert('end', f'[{ts}] {msg}\n')
        self.log_area.see('end')
        self.log_area.configure(state='disabled')

    def _clear_log(self):
        self.log_area.configure(state='normal')
        self.log_area.delete('1.0', 'end')
        self.log_area.configure(state='disabled')

    def _on_mode_change(self):
        self.file_list.set('')

    def _browse(self):
        if self.var_mode.get() == 'single':
            f = filedialog.askopenfilename(title='选择 WavEDA TSP 文件',
                filetypes=[('TSP 文件', '*.tsp'), ('所有文件', '*.*')])
            if f:
                self.file_list.set(f)
        else:
            d = filedialog.askdirectory(title='选择包含 TSP 文件的文件夹')
            if d:
                self.file_list.set(d)

    def _cancel(self):
        self.running = False
        self._log('[停止] 用户取消, 等待当前任务完成...')

    def _start(self):
        if self.running:
            return
        path = self.file_list.get().strip()
        if not path:
            messagebox.showwarning('提示', '请先选择文件或文件夹')
            return

        if self.var_mode.get() == 'single':
            if not os.path.isfile(path):
                messagebox.showerror('错误', f'文件不存在:\n{path}')
                return
            files = [path]
        else:
            if not os.path.isdir(path):
                messagebox.showerror('错误', f'文件夹不存在:\n{path}')
                return
            files = []
            for root_dir, _, fnames in os.walk(path):
                for fn in fnames:
                    if fn.lower().endswith('.tsp'):
                        files.append(os.path.join(root_dir, fn))
            if not files:
                messagebox.showinfo('提示', '所选文件夹中未找到 .tsp 文件')
                return

        self.running = True
        self.btn_start.configure(state='disabled')
        self.btn_cancel.configure(state='normal')
        self.progress['maximum'] = len(files)
        self.progress['value'] = 0
        thread = threading.Thread(target=self._convert_all, args=(files,), daemon=True)
        thread.start()

    def _convert_all(self, files):
        total = len(files)
        success = 0
        self._log(f'开始转换 {total} 个文件')

        self.client = None
        try:
            self.client = mph.Client(cores=1)
            self._log(f'COMSOL {self.client.version} 已连接')
        except Exception as e:
            self._log(f'[错误] 无法连接 COMSOL: {e}')
            self.root.after(0, self._finish, 0, total)
            return

        for i, tsp in enumerate(files):
            if not self.running:
                self._log('[停止] 已取消')
                break

            name = os.path.basename(tsp)
            self.root.after(0, self._update_progress, i, f'{i+1}/{total}: {name}')

            try:
                data = parse_tsp(tsp)
                model = self.client.create('Model')
                model.java.label(f'{data.name} (WavEDA->COMSOL)')
                self._build_co(model, data)

                out_dir = os.path.dirname(tsp)
                ts = datetime.now().strftime('%Y%m%d_%H%M%S')
                mph_path = os.path.join(out_dir, f'{data.name}_COMSOL_{ts}.mph')
                model.save(mph_path)
                try: self.client.remove(model.java)
                except: pass

                self._log(f'[OK] {name} -> {os.path.basename(mph_path)}')
                success += 1
            except Exception as e:
                self._log(f'[失败] {name}: {e}')

        self.root.after(0, self._finish, success, total)

    def _build_co(self, model, data):
        """构建 COMSOL 模型 (精简版, 与 waveda2comsol.py 中 build_model 逻辑一致)"""
        comp = model.java.component().create('comp1', True)
        len_unit = data.units.get('length', 'mm')
        freq_unit = data.units.get('freq', 'GHz')

        for name, val in data.vars.items():
            nl = name.lower()
            unit = freq_unit if any(k in nl for k in ['freq','frequency']) else len_unit
            model.java.param().set(name, f'{val:.4g}[{unit}]')

        if data.has_stp:
            geom = comp.geom().create('geom1', 3)
            geom.lengthUnit(len_unit)
            imp = geom.create('imp1', 'Import')
            imp.set('type', 'cad'); imp.set('filename', data.stp_file)
            imp.importData(); geom.run()

        mat_air = comp.material().create('mat_air', 'Common')
        mat_air.label('Air')
        mat_air.propertyGroup('def').set('relpermittivity', ['1','0','0','0','1','0','0','0','1'])
        mat_air.propertyGroup('def').set('relpermeability', ['1','0','0','0','1','0','0','0','1'])
        mat_air.propertyGroup('def').set('electricconductivity', ['0[S/m]','0','0','0','0[S/m]','0','0','0','0[S/m]'])
        mat_air.selection().all()

        mc = 0
        for m in data.materials:
            if 'air' in m.name.lower() or 'pec' in m.em_type.lower(): continue
            if m.epsr <= 1.01 and m.mur <= 1.01: continue
            mc += 1; eps_s = str(m.epsr)
            cmat = comp.material().create(f'mat_{mc}', 'Common')
            cmat.label(m.name)
            cmat.propertyGroup('def').set('relpermittivity', [eps_s,'0','0','0',eps_s,'0','0','0',eps_s])
            cmat.propertyGroup('def').set('relpermeability', ['1','0','0','0','1','0','0','0','1'])
            cmat.propertyGroup('def').set('electricconductivity', [f'{m.sigma}[S/m]','0','0','0',f'{m.sigma}[S/m]','0','0','0',f'{m.sigma}[S/m]'])

        phys = comp.physics().create('emw', 'ElectromagneticWaves', 'geom1')
        phys.label('电磁波')
        for i, p in enumerate(data.ports):
            tag = f'lport{i+1}'
            try: phys.create(tag, 'LumpedPort', 2)
            except:
                try: phys.create(f'lport_{i+1}', 'LumpedPort', 2)
                except: pass

        pec_tag = 'pec_user'
        try: phys.create(pec_tag, 'PerfectElectricConductor', 2)
        except:
            for k in range(1, 100):
                try: phys.create(f'pec_{k}', 'PerfectElectricConductor', 2); break
                except: continue

        mesh = comp.mesh().create('mesh1')
        mesh.create('ftet1', 'FreeTet')
        mesh.create('size1', 'Size').set('hauto', '4')
        mesh.run()

        std = model.java.study().create('std1')
        if data.freq:
            fs = data.freq[0]
            std.create('freq', 'Frequency').set('plist',
                f'range({fs.start:.4g}[{freq_unit}],{fs.step:.4g}[{freq_unit}],{fs.stop:.4g}[{freq_unit}])')

        res = model.java.result()
        res.table().create('tbl1', 'Table')
        pg = res.create('pg_S11', 'PlotGroup1D')
        pg.label('S参数 (dB)')
        pg.create('glob1', 'Global').set('expr', [f'emw.S{i+1}{i+1}dB' for i in range(min(len(data.ports),2))])

    def _on_close(self):
        """安全关闭: 断开 COMSOL -> 销毁窗口"""
        self.running = False
        if self.client:
            try: self.client = None
            except: pass
        self.root.destroy()

    def _update_progress(self, i, msg):
        self.progress['value'] = i
        self.lbl_progress.configure(text=msg)

    def _finish(self, success, total):
        self.running = False
        self.progress['value'] = total
        self.lbl_progress.configure(text=f'完成: {success}/{total} 成功')
        self._log(f'==== 转换完成: {success}/{total} 成功 ====')
        self.btn_start.configure(state='normal')
        self.btn_cancel.configure(state='disabled')


def main():
    root = tk.Tk()
    app = ConverterApp(root)
    root.mainloop()


if __name__ == '__main__':
    main()
