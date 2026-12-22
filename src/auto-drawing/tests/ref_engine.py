"""Bản Python đối chiếu cho H871_AUTO_DRAWING_ENGINE_PHASE1.lsp (cùng logic, cùng hằng số)."""
SHEETS=[("A4",297,210),("A3",420,297),("A2",594,420),("A1",841,594),("A0",1189,841)]
SCALES=[50,20,10,5,2,1,0.5,0.2,0.1,0.05,0.02,0.01]
MARGIN=10; TB=40; GAP=30; MIN_SCALE=0.5
def front_dims(x,y,z,rule="largest-face"):
    a,b,c=sorted((x,y,z),reverse=True)
    return (a,c,b) if rule=="longest-horizontal" else (a,b,c)
def fits(sh,w,h,d,s):
    return s*(w+d)+GAP<=sh[1]-2*MARGIN and s*(h+d)+GAP<=sh[2]-2*MARGIN-TB
def choose(x,y,z,rule="largest-face"):
    w,h,d=front_dims(x,y,z,rule)
    for sh in SHEETS:
        s=next((s for s in SCALES if fits(sh,w,h,d,s)),None)
        if s and s>=MIN_SCALE: return sh[0],s
    return None,None
if __name__=="__main__":
    # Giá trị tính tay (A4 khả dụng 277 x 150 mm; A3 400 x 237; A2 574 x 360)
    cases={(100,50,10):("A4",2),(200,100,20):("A4",1),(300,200,20):("A4",0.5),
           (1000,300,50):("A2",0.5),(5000,2000,100):(None,None)}
    for k,v in cases.items():
        got=choose(*k); assert got==v,(k,got,v); print("OK",k,got)
