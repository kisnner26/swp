"""Generate the dimensioned r06 SVG set. Python 3.11+, librsvg and poppler."""
from pathlib import Path
from html import escape
from xml.etree import ElementTree as ET
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED
import csv
import math
import re

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/planos/r06"
OUT.mkdir(parents=True,exist_ok=True)
if not (OUT/'README.md').exists() and (ROOT/'README.md').exists():
    (OUT/'README.md').write_bytes((ROOT/'README.md').read_bytes())
K, M, A, G = '#182328', '#596669', '#a44018', '#93a19d'
paper = '#f6f5f0'
metal, ebony, tint = ('url(#'+n+')' for n in ('steel','ebony','silica'))
defs = '<defs>'
for key, colors, angle in [
 ('steel','454946 fefbf2 a9aca5 676a6b fefefe 989992 383a38','0.21'),
 ('ebony','535552 1c1d1e 0c0e10 1c1c1b 050606 373939','0.07'),
 ('silica','22272d 818b92 d5d7d1 848681 474743 202123','0.4')]:
    stops = colors.split()
    defs += f'<linearGradient id="{key}" x2="{angle}" y2="1">'+''.join(
        f'<stop offset="{i/(len(stops)-1)}" stop-color="#{c}"/>' for i,c in enumerate(stops))+'</linearGradient>'
defs += '<pattern id="hatch" patternUnits="userSpaceOnUse" width="3" height="3"><path d="M0 3L3 0" stroke="#536b71" stroke-width=".24"/></pattern></defs>'

def p(d,c=K,w=.28,f='none',dash=''):
    return f'<path d="{d}" fill="{f}" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-dasharray="{dash or "none"}"/>'
def t(x,y,s,z=4,c=K,a='start',bold=False):
    return f'<text x="{x}" y="{y}" font-size="{z}" fill="{c}" text-anchor="{a}" font-family="Helvetica Neue,Arial,sans-serif" font-weight="{600 if bold else 400}">{escape(str(s))}</text>'
def rect(x,y,w,h,f='none',c=K,r=0):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke="{c}" stroke-width=".28"/>'
def circ(x,y,r,f='none',c=K):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" stroke="{c}" stroke-width=".23"/>'
def group(s,x=0,y=0,k=1,transform=''):
    return f'<g transform="translate({x} {y}) scale({k}) {transform}">{s}</g>'
def layer(key,s):
    return f'<g id="{key}" inkscape:groupmode="layer" inkscape:label="{key}">{s}</g>'
def both(s):
    return s+group(s,144,0,1,'scale(-1 1)')
def axis(d):
    return p(d,'#34747e',.18,dash='5 1 1 1')
def cross(x,y,r=3):
    return axis(f'M{x-r} {y}h{2*r} M{x} {y-r}v{2*r}')
def dim(a,b,h,y,s):
    d=1 if h<y else -1
    return (p(f'M{a} {y}V{h-2*d} M{b} {y}V{h-2*d} M{a} {h}H{b}',A,.19)+
            p(f'M{a} {h}l2.5 -.7v1.4Z M{b} {h}l-2.5 -.7v1.4Z',A,.1,A)+
            t((a+b)/2,h-2,s,3.9,A,'middle',True))
def vd(a,b,h,y,s):
    return group(dim(-b,-a,h,y,s),transform='rotate(-90)')
def lead(x,y,u,v,s,right=True):
    m=1 if right else -1
    return circ(x,y,.85,A,A)+p(f'M{x} {y}L{u} {v}h{6*m}',A,.23)+t(u+8*m,v+1.3,s,3.65,K,'start' if right else 'end')
def row(x,y,label,detail):
    return t(x,y,label,4.3,K,bold=True)+t(x,y+6,detail,3.65,M)
def rule(x,y,w=100):
    return p(f'M{x} {y}h{w}',K,.25)+''.join(p(f'M{x+i} {y}v-{4 if i%10==0 else 2 if i%5==0 else 1}',K,.18) for i in range(w+1))
def svg(w,h,body,name):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:inkscape="http://www.inkscape.org/namespaces/inkscape" width="{w}mm" height="{h}mm" viewBox="0 0 {w} {h}"><title>{name}</title>\n'+defs+'\n'+body+'</svg>\n')
files=[]
def save(stem,data):
    doc=ET.fromstring(data)
    ids=[e.attrib['id'] for e in doc.iter() if 'id' in e.attrib]
    assert len(ids)==len(set(ids))
    (OUT/(stem+'.svg')).write_text(data)
    files.append(stem)
def sheet(name,title,scale,body,note):
    num=f'{len(files)+1:02}'
    border=(rect(0,0,420,297,paper,'none')+rect(7,7,406,283,'none',G)+
        t(14,21,'swp',9,K,bold=True)+t(40,20,'/    cristal     •     revisión 06',4.4,M)+
        t(405,20,'diseño preliminar     /     '+num,4.2,A,'end')+
        p('M7 27H413 M7 260H413 M7 276H413 M262 276V290 M342 276V290',G,.25)+
        t(14,41,title,8,K,bold=True)+t(405,40,'a3    /    '+scale,4.2,M,'end')+
        t(14,270,note,3.9,K)+t(14,285,'solo para maqueta    /    dimensiones nominales en mm',3.95,A)+
        t(268,285,'swp–06–'+num,4.5,K,bold=True)+t(405,285,'no mecanizar',3.9,A,'end'))
    save(num+'-'+name,svg(420,297,layer('marco',border)+body,title))
# Absolute paths, in millimetres. All exports share these control points.
outline = 'M0 3 Q0 0 5 0 L49 0 Q58 0 66 3 Q72 5 78 3 Q86 0 95 0 L139 0 Q144 0 144 3 L144 11 L140 14 L137 32 Q135 41 126 41 L98 41 Q86 41 82 30 L77 16 Q72 9 67 16 L62 30 Q58 41 46 41 L18 41 Q9 41 7 32 L4 14 L0 11 Z'
window = 'M9 10 Q9 5 15 5 L52 5 Q61 5 61 12 L55 29 Q53 36 44 36 L21 36 Q13 36 12 28 Z'
arm = 'M0 2 Q0 0 2 0 L60 0 L95 3 Q111 3 123 12 L138 23 Q140 24 140 26 Q140 29 137 29 L119 19 Q109 14 95 14 L2 14 Q0 14 0 12 Z'
tip = 'M118 13 Q119 11 122 13 L137 24 Q141 28 136 27 L120 18 Q117 16 118 13 Z'
pocket = 'M3 2 L57 2 L57 12 L3 12 Z'
block = 'M5 3 L55 3 L55 11 L5 11 Z'
# Exact reflection of the window without CAD transforms.
def commands(d):
    for opcode, coords in re.findall(r'([MLQZ])([ 0-9.]+|$)',d):
        values = [float(x) for x in coords.split()]
        assert len(values)==dict(M=2,L=2,Q=4,Z=0)[opcode]
        yield opcode, values

def reflect(d):
    return ' '.join(op+(' '.join(f'{(144-v if i%2==0 else v):g}' for i,v in enumerate(vs))) for op,vs in commands(d))
other=reflect(window)
def face(color=True):
    art = p(outline,K,.15,ebony if color else 'none')
    for w in (window,other):
        if color:
            art += p(w,'#999991',.84,tint)+p(w,'#e2ded1',.18)
        else:
            art += p(w,K,.16)
    if color:
        art += both(p('M2 3 L6 3 L6 10 L2 10 Z',M,.1,metal)+circ(4,4.5,.46,K)+circ(4,8.5,.46,K)+
                    p('M3 1 Q31 .7 51 1 Q58 1 64 3','#b8b4aa',.22)+
                    p('M22 5 L18 35 M38 5 L34 36 M51 5 L47 35','#242723',.72)+
                    p('M23 5 L19 35 M39 5 L35 36 M52 5 L48 35','#c6c3b7',.1))
    return art
def side(color=True):
    f=lambda fill:fill if color else 'none'
    return (p(arm,K,.14,f(ebony))+p(tip,M,.15,f('#292927'))+
            p('M7 1 L58 1 Q65 1 66 5 Q66 12 58 13 L7 13 Z',M,.17,f('#252522'))+
            p('M1 2 L6 2 L6 12 L1 12 Z',K,.1,f(metal))+
            p('M13 5 L20 5 L20 9 L13 9 Z',G,.12,f('#ffe259'))+
            circ(33,7,5,f(metal))+circ(33,7,4,f('#161714'),'#e2b63a' if color else K)+
            p('M46 4 L53 4 L53 10 L46 10 Z',G,.15,f('#33322e')))
sheet('conjunto','montura activa   /   elevación exterior','2:1',
    layer('frontal',group(face(),66,70,2))+layer('perfil',group(side(),66,188,2))+
    layer('referencias',lead(100,72,84,57,'aro ahumado',False)+lead(210,86,232,58,'puente integral')+
          lead(305,135,333,160,'espejo')+lead(99,202,66,228,'pulsador',False)+
          lead(132,202,158,228,'selector ø 10')+lead(326,228,350,206,'apoyo nam')+
          t(66,175,'f01    /    frente',4,M)+t(66,249,'p01    /    exterior de patilla de control',4,M)),
    'acabados conceptuales. controles exteriores sin taladro definido. confirmar masa, transmisión y contacto acústico antes de cerrar el diseño.')
sheet('frontal','f01   /   coordenadas del frontal','2:1',
    layer('perfil',group(p(outline),66,92,2))+layer('vanos',group(p(window)+p(other),66,92,2))+
    layer('ejes',axis('M210 60V226 M55 133H366')+''.join(cross(x,108,6) for x in (78,342))+''.join(cross(x,133,6) for x in (136,284)))+
    layer('cotas',dim(66,354,58,95,'144')+dim(78,342,78,104,'132 entre pivotes')+
          vd(92,174,378,342,'41')+vd(102,164,44,86,'31')+
          ''.join(dim(a,b,200,179,n) for a,b,n in zip([66,84,188,232,336],[84,188,232,336,354],[9,52,22,52,9]))+
          dim(136,284,227,206,'74 entre centros geométricos'))+
    layer('origen',t(18,247,'origen en la esquina superior izquierda de la caja frontal   /   x a la derecha   /   y hacia abajo   /   pivotes proyectados (6, 8) y (138, 8)',3.9,M)),
    '9 + 52 + 22 + 52 + 9 = 144. la separación entre cajas de los vanos no define el apoyo nasal. los centros geométricos no son centros pupilares.')
sheet('vano','v01   /   contorno maestro del vano','4:1',
    layer('perfil',group(p(window,K,.14),-5,57,4))+
    layer('caja',axis('M31 77H239V201H31Z M135 66V214 M20 139H250')+cross(135,139,5))+
    layer('cotas',dim(31,239,60,77,'52')+vd(77,201,256,239,'31'))+
    layer('curvas',''.join(p(d,A,.28,dash='1 1') for d in ['M31 97V77H55','M203 77H239V105','M215 173L207 201H171','M79 201H47L43 169'])+
      ''.join(circ(x,y,1,A,A) for x,y in [(31,77),(239,77),(207,201),(47,201)])+
      ''.join(circ(x,y,.86,paper,K)+t(x+2,y+dy,'p'+str(i),3.3) for i,(x,y,dy) in enumerate([(31,97,5),(55,77,6),(203,77,6),(239,105,-4),(215,173,4),(171,201,-4),(79,201,-4),(43,169,-3)])))+
    layer('tabla',t(276,65,'punto        final x, y        control x, y',4.1,M)+
      ''.join(t(276,80+15*i,f'p{i}',4,K,bold=True)+t(305,80+15*i,xy,4)+t(348,80+15*i,q,4,A) for i,(xy,q) in enumerate([('9, 10','inicio'),('15, 5','9, 5'),('52, 5','recta'),('61, 12','61, 5'),('55, 29','recta'),('44, 36','53, 36'),('21, 36','recta'),('12, 28','13, 36')]))+
      row(276,207,'cierre    /    p7 a p0','segmento recto. coordenadas en f01.')+
      row(276,230,'v02    /    reflejo','x₂ = 144 − x₁     ·     y₂ = y₁')+
      t(30,236,'nodos en negro    /    controles de bézier cuadrática en naranja',4,M)),
    'geometría del hueco visible. la celda necesita un borde de sellado, contactos y sujeción propios. no recortar el lcd con esta curva.')
sheet('patilla','p01   /   control y volumen reservado','2:1   •   a–a   8:1',
    layer('piel',group(side(False),52,83,2))+
    layer('cavidad',group(p(pocket,A,.16,dash='1 1')+p(block,'#34747e',.16,dash='.65 .5'),52,83,2))+
    layer('ejes',axis('M38 97H228 M58 77V124 M118 74V120 M150 77V122')+t(152,78,'a',3.4)+t(152,121,'a',3.4))+
    layer('cotas',dim(52,332,57,82,'140 proyectados')+dim(52,172,72,81,'60 rectos')+vd(83,111,41,52,'14')+
        dim(58,166,136,113,'54')+vd(83,141,351,335,'29'))+
    layer('corte',rect(45,142,64,112,'url(#hatch)',K,6)+
        rect(57,158,40,80,paper,A,1)+rect(61,166,32,64,'#d8e2e1',M)+vd(158,238,119,99,'10')+
        dim(57,97,248,238,'5')+t(15,162,'a–a',4,A))+
    layer('notas',row(143,162,'piel de referencia    /    60 × 14 × 8','sección a–a a 49 mm del extremo. paredes de 2 arriba y abajo, 1,5 a cada lado.')+
        row(143,187,'cavidad    /    54 × 10 × 5','desde (3, 2) hasta (57, 12). bloque de ensayo centrado de 50 × 8 × 4.')+
        row(143,212,'centros    /    coordenadas locales u, v','pivote (3, 7)    ·    pulsador (16,5 ; 7)    ·    rueda (33, 7). eje de giro vertical.')+
        row(143,237,'interferencia pendiente','reservar espacio para el mando y el inserto de bisagra antes de congelar el hueco.')),
    'las líneas discontinuas representan volúmenes de prueba. el selector de ø 10 es exterior. su eje es normal a la cara lateral.')
# Top view: z measured rearward from the outer face, joint centre at z=10.
def top_arm(x):
    return rect(x-4,7,8,60,'#d8e2e1')+p(f'M{x-4} 67 L{x-3} 147 H{x+3} L{x+4} 67',K,.28,'#d8e2e1')+circ(x,10,.75,K)+cross(x,10)
sheet('planta','g01   /   planta y barrido de cierre','1:1   •   hipótesis de articulación',
    layer('abierta',group(rect(0,0,144,6,'url(#hatch)')+top_arm(6)+top_arm(138)+
          dim(6,138,-9,4,'132')+vd(0,147,-10,0,'147')+dim(10,134,77,68,'124 libres')+
          axis('M72 0V147')+t(72,119,'abierta',4,M,'middle'),36,74))+
    layer('plegada',group(rect(0,0,144,6,'url(#hatch)')+rect(1,6,140,8,'none',K)+rect(3,6,140,8,'none',A)+
          rect(6,6,132,8,'#d28362',A)+cross(6,10)+cross(138,10)+dim(6,138,28,16,'132 entre ejes'),238,66)+
          group(rect(0,0,144,6,'url(#hatch)')+rect(3,7,140,8,'#d8e2e1')+rect(1,16,140,8,'#d8e2e1')+
          cross(6,11)+cross(138,20)+vd(11,20,157,145,'9'),238,161))+
    layer('criterios',row(237,118,'01    /    colisión prevista','dos tramos de 8 en el mismo plano de cierre.')+
          t(237,134,'el naranja señala el tramo común entre ejes.',3.6,M)+
          row(237,207,'02    /    alternativa de maqueta','planos centrales a z = 11 y 20. separación libre de 1.')+
          t(237,224,'exige replantear el anclaje. no sumar ambas vistas.',3.6,M)+
          t(36,237,'z del pivote = 10     /     10 + (140 − 3) = 147',4,A)),
    'envolventes en planta, sin rueda, salientes ni flex. comprobar el barrido completo en 3d. no dimensionar el estuche con este esquema.')
layers=[1.2,.4,2.4,.4,1.6]
assert math.isclose(sum(layers),6)
sheet('optica','b–b   /   retención de la celda','20:1   •   borde superior en x = 35',
    layer('seccion',rect(66,92,120,58,'url(#hatch)')+
          ''.join(rect(66+20*sum(layers[:i]),150,20*th,[42,42,92,42,42][i],fill)
          for i,(th,fill) in enumerate(zip(layers,['url(#hatch)','#9eafae',tint,'#9eafae','url(#hatch)'])))+
          axis('M35 192H211')+p('M44 220H211l-4 -2m4 2 -4 2',A)+t(36,216,'luz',3.5,A)+t(200,216,'ojo',3.5,A))+
    layer('cotas',dim(66,186,59,92,'6')+vd(92,192,46,65,'5')+vd(150,192,207,187,'2,1')+
          ''.join(dim(a,b,80 if i%2==0 else 69,92,n) for i,(a,b,n) in enumerate(zip([66,90,98,146,154],[90,98,146,154,186],['1,2','0,4','2,4','0,4','1,6']))))+
    layer('tabla',row(235,69,'de exterior a interior    /    z creciente','labio 1,2   +   junta 0,4   +   celda 2,4')+
          t(235,85,'+   junta 0,4   +   retén 1,6   =   6,0',4,K)+
          row(235,112,'solape de prueba    /    2,1','la muestra inerte empieza en y = 2,9.')+
          t(235,128,'el vano empieza en y = 5. quedan 2,9 de pared superior.',3.65,M)+
          row(235,156,'validar antes del alojamiento','medir área inactiva, espesor máximo, radios y salida flex.')+
          t(235,172,'revisar compresión permitida y apoyo perimetral.',3.65,M)+
          row(235,200,'punto de parada','la suma nominal no incluye juego ni precarga.')+
          t(235,216,'no fijar el retén sin datos del proveedor.',3.65,M)),
    'el detalle solo representa una sección local. no prolongar el solape de 2,1 a todo el contorno sin comprobar el espesor del aro.')
pin_range=(1.48,1.50)
hole_range=(1.54,1.58)
assert [round(hole_range[i]-pin_range[1-i],2) for i in range(2)]==[.04,.10]
sheet('bisagra','h01   /   probeta de articulación','12:1   •   alzado seccionado',
    layer('barriletes',rect(51,88,62.64,42,'url(#hatch)')+rect(132.36,88,20.64,42,'url(#hatch)')+
          rect(51,190,62.64,42,'url(#hatch)')+rect(132.36,190,20.64,42,'url(#hatch)')+
          rect(93,131.2,20.64,57.6,'#cedbda')+rect(132.36,131.2,63,57.6,'#cedbda')+
          rect(114,80,18,160,metal)+axis('M123 68V252'))+
    layer('cotas',dim(114,132,61,80,'ø 1,50')+vd(88,232,28,51,'12')+
          vd(88,130,208,153,'3,5')+vd(131.2,188.8,208,196,'4,8')+vd(190,232,208,153,'3,5')+
          lead(146,130.6,167,105,'0,10'))+
    layer('notas',row(230,67,'pila axial de prueba','3,5 + 0,10 + 4,8 + 0,10 + 3,5 = 12')+
          row(230,98,'pasador cilíndrico    /    ø 1,48 a 1,50','taladro común    /    ø 1,54 a 1,58')+
          row(230,129,'juego diametral extremo','mín. 1,54 − 1,50 = 0,04    /    máx. 1,58 − 1,48 = 0,10')+
          row(230,160,'eje y    /    origen en f01','pila centrada a y = 8. extremos y = 2 e y = 14.')+
          row(230,191,'interferencia en la esquina','el aro no llega a y = 14 en toda la huella de la bisagra.')+
          row(230,222,'ensayo aislado','medir holgura, par de giro y desgaste. prever retención axial.')),
    'rangos propuestos únicamente para comparar probetas. faltan material, fijaciones, topes, ciclo de vida y camino del flex.')
sheet('sistema','e01   /   arquitectura funcional','diagrama sin escala   •   interfaces por verificar',
    layer('dominios',rect(16,63,99,130,'#edf0ed',G,3)+rect(153,63,151,130,'#e1e8e5',G,3)+rect(337,63,68,130,'#edf0ed',G,3)+
          t(22,74,'01    /    mac',4.3,K,bold=True)+t(160,74,'02    /    montura',4.3,K,bold=True)+t(343,74,'03    /    estuche',4.3,K,bold=True))+
    layer('bloques',''.join(rect(x,y,w,19,paper,M,2)+t(x+w/2,y+11.2,label,3.6,K,'middle') for x,y,w,label in [
          (22,84,87,'presentación real'),(22,123,87,'borrador de dictado'),(22,161,87,'app y perfiles'),
          (160,84,58,'reloj + pll'),(238,84,59,'driver → 2 celdas'),(160,123,58,'audio externo'),(238,123,59,'apoyo nam'),
          (160,161,58,'rueda + botón'),(238,161,59,'energía · reserva'),
          (343,84,56,'pantalla'),(343,123,56,'accesorios'),(343,161,56,'carga externa')]))+
    layer('enlaces',p('M109 93H160l-3 -1.5m3 1.5 -3 1.5 M218 93H238l-3 -1.5m3 1.5 -3 1.5 M238 132H218l3 -1.5m-3 1.5 3 1.5 M160 132H109l3 -1.5m-3 1.5 3 1.5 M160 170H109l3 -1.5m-3 1.5 3 1.5',A,.4)+
          t(134,90,'ble',3.7,A,'middle')+t(134,129,'usb',3.7,A,'middle')+t(134,167,'perfil',3.7,A,'middle')+
          p('M343 170H297',M,.3,dash='2 1')+t(320,167,'pendiente',3.2,M,'middle'))+
    layer('decisiones',row(17,211,'sincronía prioritaria','medir cadencia, latencia y deriva óptica.')+
          row(153,211,'separar la prueba de audio','probar el sensor con interfaz usb fuera del aro.')+
          row(297,211,'accesorios externos','reservar masa y calor fuera de la cara.')+
          t(17,245,'bloqueo mecánico     /     esp32-c3-mini-1 de 13,2 de ancho frente a 10 de cavidad. exceso transversal de 3,2 en plano.',4.1,A)),
    'interfaces lógicas. faltan consumo, esquemático, radio, aislamiento y disipación. no es un pinout eléctrico ni un diseño de pcb.')
sheet('contacto','n01   /   apoyo de contacto desmontable','4:1   •   estudio sobre maqueta',
    layer('perfil','<g clip-path="url(#clip)">'+group(p(arm,K,.14,'url(#hatch)')+p(tip,K,.16,ebony),-242,58,4)+'</g>'+
          '<defs><clipPath id="clip"><rect x="17" y="47" width="325" height="135"/></clipPath></defs>')+
    layer('ejes',cross(274,139,9)+lead(274,139,313,88,'centro de prueba')+
          t(18,137,'detalle parcial de la cola',4.4,M)+t(18,145,'u = 129    /    v = 20,25',4.4,A))+
    layer('apoyos',''.join(circ(x,209,d*2,'#e2e5e1')+circ(x,209,d,metal)+cross(x,209,5)+
          dim(x-d*2,x+d*2,250,211+d*2,'ø '+str(d)) for x,d in zip((62,140,222),(10,12,14))))+
    layer('notas',row(273,188,'tres discos de comparación','probar uno por vez en una cabeza de maqueta.')+
          row(273,211,'ajustar la extensión flexible','el disco sobresale del extremo. falta el soporte.')+
          row(273,234,'evitar presión y vibración','validar el acoplamiento antes de definir el anclaje.')),
    'posición nominal en la cara interna. el contorno negro exterior indica la zona de apoyo. no se ha seleccionado cápsula, cable ni elastómero.')
bom=[
 ('f01','1','frontal','144 × 41 × 6','cartulina / maqueta','apoyo nasal y curvatura'),
 ('v01 / v02','2','vanos','52 × 31 cada caja','abertura visible','borde de sellado del lcd'),
 ('b01','2','muestra inerte','espesor 2,4','lámina de ensayo','obtener contorno del proveedor'),
 ('j01','4','juntas','espesor 0,4','reserva de sección','compresión y adhesivo'),
 ('r01','2','retenes','espesor 1,6','reserva de sección','fijación sin carga puntual'),
 ('p01 / p02','2','patillas','140 proyectados','perfil común','cierre y reparto de masa'),
 ('h01','2','bisagras','pila axial 12','probetas separadas','insertos, par y fatiga'),
 ('e01','1','bloque de prueba','50 × 8 × 4','inerte, sin batería','comprobar controles y flex'),
 ('c01','1','selector','ø 10 exterior','volumen simulado','saliente y profundidad'),
 ('c02','1','pulsador','7 × 4 exterior','volumen simulado','carrera y sellado'),
 ('n01','1','apoyo nam','ø 10 / 12 / 14','elegir un tamaño','soporte y señal acústica')]
table=''
for j,values in enumerate([('ref.','n.º','elemento','nominal','estado','falta definir')]+bom):
    y=60+j*14
    table+=p(f'M15 {y+4}H405',G,.16)
    for x,value in zip([16,55,74,144,216,303],values):
        table+=t(x,y,value,3.8,A if not j or x==16 else K,bold=not j)
sheet('piezas','lista de referencia   /   maqueta mecánica','sin escala',
      layer('lista',table)+layer('control',row(16,235,'01   /   papel','medir caja, centros y puente.')+
        row(148,235,'02   /   volumen inerte','probar giro, apoyos y límites del alojamiento.')+
        row(290,235,'03   /   revisión','registrar desvíos antes del cad 3d.')),
      'lista de estudio, no de compra. v01 y v02 son huecos. ni el estuche ni los circuitos tienen todavía dimensiones de fabricación.')
template=(t(16,21,'swp    /    cristal    06',7,K,bold=True)+t(16,30,'a4    /    1:1    /    maqueta de papel    /    mm',4,M)+
          t(16,48,'f01    /    144 × 41     ·     52 – 22 – 52',4,A)+
          group(p(outline,K,.17)+p(window,K,.16)+p(other,K,.16)+both(cross(6,8,2)+cross(35,20.5,3)),33,58)+
          t(16,116,'p01 y p02    /    140 de proyección    ·    duplicar en espejo',4,A)+
          group(p(arm,K,.16)+cross(3,7,2)+p(pocket,M,.14,dash='1 1')+circ(33,7,5),35,126)+
          group(p(arm,K,.16)+cross(3,7,2)+p(pocket,M,.14,dash='1 1'),35,165)+
          t(16,208,'n01    /    discos de prueba',4,A)+
          ''.join(circ(x,224,d/2)+t(x,237,d,3.5,M,'middle') for x,d in zip([40,80,120],[10,12,14]))+
          rect(157,211,20,20)+t(167,237,'20 × 20',3.5,M,'middle')+
          rule(55,256)+t(55,263,'0',3.4)+t(155,263,'100 mm',3.4,K,'end')+
          t(16,276,'imprimir al 100 % sin ajustar. comprobar barra y cuadrado con regla.',3.8,A)+
          t(16,284,'recortar solo el perfil y los vanos. cruces y líneas discontinuas son referencias.',3.6))
save('11-plantilla',svg(210,297,layer('plantilla',template),'plantilla a4 de control'))
pages=files.copy()

# Untransformed geometry for CAD. The extra millimetre on each edge prevents stroke clipping.
paths={'f01':outline,'v01':window,'v02':other,'p01':arm,'n01-zona':tip,'reserva':pocket,'bloque':block}
for stem,keys in [('perfil-frontal',['f01','v01','v02']),('perfil-patilla',['p01']),('vano-izq-plano',['v01']),('vano-der-plano',['v02'])]:
    w,h=(140,29) if keys==['p01'] else (144,41)
    data=svg(w+2,h+2,''.join(f'<path id="{key}" d="{paths[key]}" fill="none" stroke="black" stroke-width=".08"/>' for key in keys),stem)
    data=data.replace('viewBox="0 0 ','viewBox="-1 -1 ')
    save(stem,data[:data.index('<defs>')]+data[data.index('</defs>')+7:])
with (OUT/'curvas.csv').open('w',newline='') as file:
    writer=csv.writer(file,lineterminator='\n')
    writer.writerow(['ref','n','tipo','x_mm','y_mm','control_x_mm','control_y_mm'])
    for key,d in paths.items():
        for i,(op,v) in enumerate(commands(d)):
            writer.writerow([key,i,op,*(v[-2:] or ['','']),*(v[:-2] or ['',''])])
with (OUT/'inventario.csv').open('w',newline='') as file:
    writer=csv.writer(file,lineterminator='\n')
    writer.writerow(['ref','cantidad','elemento','nominal_mm','estado','pendiente'])
    writer.writerows(bom)
assert reflect(other)==window
assert 9+52+22+52+9==144 and 138-6==132
assert math.isclose(2*3.5+4.8+2*.1,12)
# Endpoints include the extrema in these four profiles. No control point
# may lie outside the nominal box, which bounds each quadratic segment.
for profile,expected in [(outline,(0,0,144,41)),(window,(9,5,61,36)),
                         (other,(83,5,135,36)),(arm,(0,0,140,29))]:
    vertices=[v[-2:] for op,v in commands(profile) if op!='Z']
    x,y=zip(*vertices)
    assert (min(x),min(y),max(x),max(y))==expected
    for op,v in commands(profile):
        if op=='Q':
            assert min(x)<=v[0]<=max(x) and min(y)<=v[1]<=max(y)

for key,d in paths.items():
    assert d.endswith('Z') and len(list(commands(d)))==len(re.findall('[A-Z]',d)), key
with TemporaryDirectory() as temp:
    pdfs=[]
    for stem in pages:
        pdf=str(Path(temp)/(stem+'.pdf'))
        run(['rsvg-convert','-f','pdf','-o',pdf,str(OUT/(stem+'.svg'))],check=True)
        pdfs.append(pdf)
    run(['pdfunite',*pdfs,str(OUT/'cristal-06.pdf')],check=True)
    (OUT/'plantilla-a4.pdf').write_bytes(Path(pdfs[-1]).read_bytes())
with ZipFile(OUT/'cristal-06.zip','w',ZIP_DEFLATED) as bundle:
    for name in [*(f+'.svg' for f in files),'curvas.csv','inventario.csv','cristal-06.pdf','plantilla-a4.pdf','README.md']:
        bundle.write(OUT/name,name)
    bundle.write(Path(__file__),'tools/cristal.py')
print(f'{len(files)} svg · {len(pages)} páginas · {len(paths)} perfiles')
