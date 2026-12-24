import csv,sys,re,os
src,dst=sys.argv[1],sys.argv[2]
MOD={'ANNOTATION':'Annotation (bản vẽ 2D)','3D_DOCUMENTATION':'3D Documentation (ghi chú/kích thước 3D)','AdvAssembly_Parametrics':'Advanced Assembly + Parametrics + Animation','DESIGNINFO':'Design Info (doc3d text category)','DesignAdvisor':'Design Advisor (FEA)','DesignSimp':'Design Simplification','Granite':'Creo Simulate / Pro/TOOLMAKER link','INSPECTION':'Inspection','MachiningAdvisor':'Machining Advisor','ModelManager':'Model Manager (CSV/DB, browser)','MoldBaseAdvisor':'Mold Base Advisor','MoldDesignAdvisor':'Mold Design Advisor','PEWMSD':'WorkManager Desktop (PDM/BOM UI)','SOLIDLIB':'Solid Library (thư viện chi tiết chuẩn)','STEP':'STEP import/export','SheetAdvisor':'Sheet Metal Advisor','UWGM':'Windchill integration','VpBackgrounds':'Nền viewport','hrdump':'HR-Dump','palettes':'Bảng màu','sdpcb':'PCB interface'}
def mod(p): 
    t=p.split('/')[0]; return MOD.get(t,'Modeling core (SolidDesigner)') if '/' in p else 'Modeling core (SolidDesigner)'
def cat(p):
    b=os.path.basename(p); e=os.path.splitext(b)[1].lower()
    if b.endswith('avail_cmds.cmd'): return ('C01','Command registry','Khai báo lệnh: tên, title, :action, :enable, ảnh. Triple Application–Group–Command là khóa duy nhất.')
    if e=='.mub': return ('C02','Menu bar / toolbar','Thanh menu chính (start-submenu / separator).')
    if e=='.tlb': return ('C02','Menu bar / toolbar','Toolbar (win-user-toolbar): nhóm nút lệnh tham chiếu lệnh trong command registry.')
    if e=='.pum': return ('C03','Context menu','Popup/chuột phải; presel_* hiện theo loại đối tượng đang preselect.')
    if e=='.acc' or b=='all_mouse_defs.lsp': return ('C04','Shortcut & chuột','Phím tắt/viết tắt lệnh (.acc) hoặc hàm gán nút chuột (all_mouse_defs).')
    if b.endswith('cmt_contents.lsp'): return ('C05','Command Mini Toolbar','Nội dung CMT hiện sau khi chọn đối tượng (theo kịch bản :faces, :edge, :wp...).')
    if 'browser_views' in b or 'browser_search_and_filter' in b: return ('C07','Browser view/filter','Định nghĩa view/filter/search cho Structure Browser (oli:sd-create-browser-*).')
    if b=='all_modules.dat': return ('C11','Kích hoạt module','Danh sách module: :act-fun/:deact-fun/:init/:label.')
    if b=='all_load_save_file_types.dat': return ('C10','File types / STEP','Thứ tự & tùy chọn kiểu file trong hộp thoại Load/Save.')
    if e=='.scfg': return ('C10','File types / STEP','Cấu hình STEP (AP203/AP214, màu, cấu trúc assembly) – file sinh tự động.')
    if e=='.mi': return ('C09','BOM layout (.mi)','Mẫu bố cục bảng BOM trong Annotation (DIN/ISO/custom; c=comp, f=flag, h=head; _sql = bản dùng DB).')
    if b in('am_lights.lsp','sd_lights.lsp') or e in('.bmp','.pal'): return ('C12','Giao diện (màu/đèn/nền)','Mô hình đèn, nền viewport, bảng màu.')
    if p.startswith('MoldDesignAdvisor') and b.endswith('_fncs') or 'punch_fncs' in p or 'stamp_fncs' in p or b in('sha_demoshop.lsp','sha_demoshop_func.lsp','sha_costmodel.lsp','sha_shopstable.lsp'): return ('C13','Thư viện hàm/dữ liệu advisor','Hàm tính toán/tạo hình tham số (rib, boss, punch, stamp) hoặc dữ liệu demo/cost.')
    if e=='.pkg': return ('C14','Gói model .pkg','Model package nén (linh kiện mold base/hot runner).')
    if b=='tips.txt' or e in('.data',): return ('C15','Khác','Tip hiển thị khi khởi động / dữ liệu nhỏ.')
    if b.startswith('comm_patch'): return ('C08','Macro vá','Macro ME10 vá lỗi giao tiếp WorkManager (comm_patch).')
    if 'customize' in b or b=='mb_catalog' or b.endswith('_config') or 'profile' in b or b.endswith('server_config') or b.endswith('.template'): return ('C06','Module customize','File cấu hình/hook khởi động của module (copy sang thư mục corp/site/user để sửa).')
    return ('C15','Khác','')
SPECIAL={
 'sd_avail_cmds.cmd':'Kho lệnh chính của Modeling (nhóm All + SolidDesigner, ~961 lệnh).',
 'ANNOTATION/am_avail_cmds.cmd':'Kho lệnh Annotation (~364 lệnh): Drawing, View 2D, Dimension, BOM, Plot...',
 'ANNOTATION/am_customize':'Cấu hình Annotation: khung bản vẽ, text reference, view profile, sự kiện, font, owner, đơn vị. QUAN TRỌNG cho tool bản vẽ tự động.',
 'ANNOTATION/am_wm_customize':'Annotation ↔ WorkManager: đăng ký frame/BOM macro (docu-register-frame, sd-execute-annotator-command).',
 'ANNOTATION/am_mm_customize':'Annotation ↔ Model Manager: tự động nạp macro wmam_bom.m.',
 'ANNOTATION/am_plot_customize':'Cấu hình plotter (nay nên dùng Settings browser).',
 'ANNOTATION/am_x_maintask.tlb':'Toolbar Main Tasks của Annotation (Drawing/View/Dimension...).',
 'all_modules.dat':'Danh sách module + hàm kích hoạt; xác định module nào load sớm/muộn (:init).',
 '3D_DOCUMENTATION/d3d_customize':'Cấu hình 3D Documentation (đơn vị mm/deg, kiểu ghi chú, dung sai).',
 'DESIGNINFO/dif_customize':'Đăng ký category cho 3D text (doc3d:register-doc3d-text-category).',
 'sd_browser_search_and_filter.lsp':'Filter/Search có sẵn cho Structure Browser (cột :instance-name, :modified...). Tham khảo cho Part Filter.',
 'sd_browser_views.lsp':'View và cấu hình cột của Structure Browser (oli:sd-create-browser-view/configuration).',
 'ModelManager/mm_customize':'Model Manager: nhãn trạng thái, auto-refresh, ví dụ thêm cột UDA vào browser.',
 'hrdump/hrd_customize':'HR-Dump (xuất dữ liệu hiển thị): thư mục tạm, hậu xử lý.',
 'MoldBaseAdvisor/mb_customize':'Đăng ký ~755 linh kiện mold base (register-user-component) và catalog hiển thị. 230 KB.',
 'tips.txt':'Danh sách tip khởi động (có tip về view tự cập nhật, flat view, section...).',
}
rows=list(csv.DictReader(open(src,encoding='utf-8')))
out=[]
for r in rows:
    p=r['path']; c=cat(p)
    out.append([p,c[0],c[1],mod(p),SPECIAL.get(p,c[2]),r['bytes'],r['lines'],r['command_entries'],r['defuns'],r['api_calls_sample']])
w=csv.writer(open(dst,'w',newline='',encoding='utf-8'))
w.writerow(['path','category_id','category','module','role','bytes','lines','command_entries','defuns','api_calls_sample']); w.writerows(out)
from collections import Counter
print(Counter(o[1]+' '+o[2] for o in out))
