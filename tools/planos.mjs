// genera las láminas de construcción desde la raíz con node tools/planos.mjs
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {execFileSync as run} from 'node:child_process'
import assert from 'node:assert/strict'
const dir='docs/planos/', dest=dir+'taller/', tmp='.build/planos/'
mkdirSync(tmp,{recursive:true})
mkdirSync(dest,{recursive:true})
const viewer=readFileSync(dir+'index.html','utf8')
const style=viewer.slice(viewer.indexOf('<defs>'),viewer.indexOf('</defs>')+7)
const yellow='#fff675', white='#f6f4ef', grey='#bebbb5', steel='url(#shine)', dark='#191918'
const line=(d,c=grey,w=1.5,f='none',dash='')=>`<path d="${d}" stroke="${c}" stroke-width="${w}" fill="${f}" stroke-linejoin="round" stroke-dasharray="${dash||'none'}"/>`
const rect=(x,y,w,h,r=0,f=dark,c=grey)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" stroke="${c}" stroke-width="1.4"/>`
const circle=(x,y,r,f=dark,c=white)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" stroke="${c}" stroke-width="1.4"/>`
const t=(x,y,s,size=21,c=white,anchor='start')=>`<text x="${x}" y="${y}" font-family="Helvetica Neue, sans-serif" font-size="${size}" fill="${c}" text-anchor="${anchor}">${s}</text>`
const g=(transform,s)=>`<g transform="${transform}">${s}</g>`
const rep=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('')
const axis=d=>line(d,'#b1ada6',1,'none','14 6 3 6')
const dim=(a,b,y,base,label)=>line(`M${a} ${base}V${y-8} M${b} ${base}V${y-8} M${a} ${y}H${b} M${a+8} ${y-4}l-8 4 8 4 M${b-8} ${y-4}l8 4 -8 4`,yellow,1.3)+t((a+b)/2,y-10,label,19,yellow,'middle')
const vertical=(a,b,x,base,label)=>g('rotate(-90)',dim(-b,-a,x,base,label))
const mark=(x,y,n)=>circle(x,y,17,yellow,yellow)+t(x,y+6,n,17,dark,'middle')
const info=(x,y,n,title,desc)=>mark(x+17,y-7,n)+t(x+48,y,title,23)+t(x+48,y+32,desc,18,grey)
const sections=[]
function page(name,subtitle,drawing,note){
 const num=String(sections.length+1).padStart(2,'0')
 const content=style+rect(0,0,1440,960,0,'url(#room)',dark)+
 rect(22,19,1396,922,34,'none','#575653')+
 t(63,76,'swp',42)+t(177,72,'/   construcción',21,grey)+t(1376,71,'m–'+num+'     /     rev. '+(sections.length>=6?'05':'04'),20,yellow,'end')+
 line('M62 104H1378 M62 862H1378','#62605c')+
 t(62,164,name,42)+t(1376,159,subtitle,19,grey,'end')+
 drawing+t(62,910,note,19)+t(1376,910,'mm   /   propuesta',18,yellow,'end')
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="960" viewBox="0 0 1440 960"><title>${name}</title>${content}</svg>`
 writeFileSync(dest+num+'.svg',svg)
 sections.push(num)
}
// geometría nominal común a la lámina y a la plantilla de control
const width=144, margin=9, opening=52, bridge=22, height=41
assert.equal(2*(margin+opening)+bridge,width)
const outline='M0 3 Q0 0 5 0 H49 Q58 0 66 3 Q72 5 78 3 Q86 0 95 0 H139 Q144 0 144 3 V11 L140 14 L137 32 Q135 41 126 41 H98 Q86 41 82 30 L77 16 Q72 9 67 16 L62 30 Q58 41 46 41 H18 Q9 41 7 32 L4 14 L0 11Z'
const windowShape='M9 10 Q9 5 15 5 H52 Q61 5 61 12 L55 29 Q53 36 44 36 H21 Q13 36 12 28Z'
function profile(print=false){
 const c=print?'#161616':white
 return line(outline,c,.25,print?'none':'url(#body)')+
 rep(2,i=>g(i?'translate(144 0) scale(-1 1)':'translate(0 0)',
 line(windowShape,c,.22,print?'none':'url(#glass)')+
 line('M6 4V12 M2 8H10 M31 20.5H39 M35 16.5V24.5',print?'#444':yellow,.18)))
}
const scale=8, left=144
const coords=[0,margin,margin+opening,margin+opening+bridge,width-margin,width].map(v=>left+v*scale)
page('frontal · cadena de cotas','vista ortogonal   /   simetría bilateral',
 g('translate(144 306) scale(8)',profile())+axis('M720 230V709 M103 470H1337')+
 dim(144,1296,241,314,'144')+vertical(306,634,1356,1296,'41')+
 rep(5,i=>dim(coords[i],coords[i+1],699,645,[9,52,22,52,9][i]))+
 t(144,765,'9 + 52 + 22 + 52 + 9 = 144',29)+
 t(144,809,'vano útil propuesto     52 × 31',21,grey)+
 t(799,765,'132 entre ejes de bisagra',26)+t(799,809,'centros de los vanos a 74 entre sí',21,grey),
 'los centros geométricos no determinan la distancia pupilar. comprobar el campo visual con una maqueta.')
const cavity=[54,10,5], moduleSize=[50,8,4]
assert.deepEqual(cavity.map((d,i)=>d-moduleSize[i]),[4,2,1])
page('patilla · volumen interior','a–a   /   distribución preliminar',
 rect(100,282,960,224,42,'url(#body)',white)+rect(148,314,864,160,18,'#141414')+
 rect(180,330,800,128,10,'#393d36',grey)+
 rep(3,i=>rect(361+i*154,349,114,90,4,'#191919')+rep(9,k=>line('M'+(372+i*154+11*k)+' 345v-10m0 108v10','#ddbf88',4)))+
 rect(218,383,86,16,8,yellow,yellow)+
 line('M855 347h15v94h16v-94h16v94h16v-94h16v94h17','#dcc090',4)+
 dim(100,1060,233,279,'60')+dim(148,1012,575,480,'54')+
 vertical(282,506,1110,1066,'14')+
 axis('M575 257V530')+t(587,277,'a',18,yellow)+t(587,531,'a',18,yellow)+
 rect(1190,282,128,224,26,'url(#body)',white)+rect(1214,314,80,160,6,dark)+rect(1222,330,64,128,4,'#55584e')+
 dim(1190,1318,233,279,'8')+dim(1214,1294,575,481,'5')+
 vertical(314,474,1366,1322,'10')+
 info(92,664,'1','envolvente exterior','60 × 14 × 8 en el tramo recto')+
 info(532,664,'2','hueco nominal','54 × 10 × 5 antes de fijaciones')+
 info(966,664,'3','volumen de prueba','50 × 8 × 4 con componentes')+
 t(92,796,'margen total por eje     4 longitudinal    /    2 vertical    /    1 transversal',25,yellow),
 'probar con un bloque inerte. descontar radios, pestañas y cableado antes de elegir placa o batería.')
const stack=[1.2,.4,2.4,.4,1.6],sum=a=>a.reduce((a,b)=>a+b,0)
assert.equal(sum(stack),6)
page('aro · asiento del obturador','b–b   /   corte por el borde superior',
 rect(151,285,600,112,16,'url(#body)',white)+
 rep(5,i=>{
 const x=151+sum(stack.slice(0,i))*100
 const bottom=[586,566,761,566,586][i]
 return rect(x,397,100*stack[i],bottom-397,4,['url(#body)','#877d65','url(#glass)','#877d65','url(#body)'][i],white)+mark(x+stack[i]*50,475,i+1)
 })+dim(151,751,237,281,'6,0')+dim(311,551,815,761,'2,4')+
 t(155,640,'exterior',20,grey)+t(634,640,'ojo',20,grey)+
 line('M177 694H701l-15 -8m15 8 -15 8',yellow,2)+
 info(849,273,'1','labio frontal  ·  1,2','mantener fuera del área activa')+
 info(849,381,'2','junta exterior  ·  0,4','separar el vidrio del aro')+
 info(849,489,'3','reserva óptica  ·  2,4','sustituir por el espesor medido')+
 info(849,597,'4','junta interior  ·  0,4','verificar la compresión admisible')+
 info(849,705,'5','retén trasero  ·  1,6','definir fijación tras elegir la celda'),
 'suma nominal de capas. falta definir tolerancias, salida del flex y retención sin presión sobre el lcd.')
const bore=[1.54,1.58], pin=[1.48,1.50]
assert.equal((bore[0]-pin[1]).toFixed(2),'0.04')
assert.equal((bore[1]-pin[0]).toFixed(2),'0.10')
page('bisagra · ajuste del eje','c–c   /   detalle ampliado',
 rect(135,330,196,329,16,'url(#body)')+rect(559,337,223,315,18,'url(#body)')+
 rect(201,316,303,110,16,steel)+rect(201,565,303,110,16,steel)+
 rect(357,437,371,117,17,steel)+rect(402,316,58,359,4,dark)+
 rect(404,284,54,422,7,steel)+rect(369,267,124,35,11,steel)+
 axis('M431 213V793 M109 496H792')+
 dim(404,458,750,707,'ø 1,5')+
 line('M454 351L568 232H720',yellow)+t(580,220,'ø 1,56',20,yellow)+
 info(862,280,'1','pasador de prueba','ø 1,48 a 1,50')+
 info(862,406,'2','taladro de prueba','ø 1,54 a 1,58')+
 info(862,532,'3','juego diametral','mín. 1,54 − 1,50 = 0,04')+
 t(910,600,'máx. 1,58 − 1,48 = 0,10',18,grey)+
 t(862,727,'probar giro y desgaste',26,yellow)+t(862,770,'en una probeta independiente del frontal.',19),
 'ejemplo de ajuste para una probeta. confirmar proceso, material, retención axial y radio del cable flexible.')
const pad=(x,y,r)=>circle(x,y,r,'url(#body)')+circle(x,y,r*.81,'#262423')+circle(x,y,r*.61,'#55524c')+circle(x,y,r*.41,'url(#shine)')
page('apoyo · contacto acústico','d–d   /   comparación de maquetas',
 rep(3,i=>{
 const x=277+441*i,r=90+18*i
 return line(`M${x-127} 256 Q${x+13} 287 ${x} 461`,grey,52)+
 line(`M${x-127} 256 Q${x+13} 287 ${x} 461`,'#383530',48)+
 pad(x,477,r)+dim(x-r,x+r,674,488,'ø '+[10,12,14][i])+
 t(x,745,['a   /   pequeño','b   /   medio','c   /   amplio'][i],23,white,'middle')
 })+t(720,814,'comparar estabilidad al girar la cabeza, roce al teclear y claridad de la señal.',22,yellow,'middle'),
 'diámetros exteriores de comparación. probar primero en una cabeza de maqueta. falta elegir el sensor nam.')
const mini=(s,x,y)=>g('translate('+x+' '+y+')',s)
const miniArm=rect(0,0,241,52,14,'url(#body)')+rect(12,9,217,34,6,dark)
const badge=(i,heading,a,b,icon)=>{
 const x=65+443*(i%3),y=213+315*Math.floor(i/3)
 return mini(line('M0 0H416','#65605a')+t(0,42,'0'+(i+1),23,yellow)+icon+
 t(0,196,heading,26)+t(0,236,a,19,grey)+t(0,264,b,19,grey),x,y)
}
page('construcción · maqueta pasiva','secuencia   /   sin alimentación',
 badge(0,'imprimir','usar la plantilla a tamaño real.','comprobar la barra de 100 mm.',rect(104,30,193,125,4,'#d6d2c8')+g('translate(127 66)',profile(true)))+
 badge(1,'recortar el frontal','usar cartulina. abrir los vanos','y marcar ambos ejes de giro.',g('translate(62 63) scale(2)',profile()))+
 badge(2,'simular el volumen','presentar un bloque de 50 × 8 × 4','en la cavidad de cada patilla.',mini(miniArm,80,99)+rect(96,42,209,34,6,'#665e4b',yellow)+axis('M110 79V128 M282 79V128'))+
 badge(3,'ensayar la bisagra','medir eje y taladro en la probeta.','descartar si hay roce o bloqueo.',rect(98,65,213,55,9,steel)+circle(204,93,52,'url(#body)')+circle(204,93,26,steel)+axis('M204 22V164'))+
 badge(4,'probar el asiento','usar una muestra inerte de 2,4.','revisar borde, juntas y retén.',rep(5,i=>rect(92+48*i,43,28,103,5,i===2?'url(#glass)':'url(#body)'))+axis('M66 96H357'))+
 badge(5,'revisar el conjunto','presentar las piezas sin adhesivo.','anotar interferencias y corregir.',rep(3,i=>pad(108+98*i,95,32+5*i))),
 'fin de la maqueta pasiva. comprobar el ajuste antes de encargar piezas. viabilidad óptica pendiente.')
const printT=(x,y,s,size=3.6)=>t(x,y,s,size,'#181818')
const template=`<svg xmlns="http://www.w3.org/2000/svg" width="210mm" height="297mm" viewBox="0 0 210 297">
<rect width="210" height="297" fill="white"/>
${printT(16,21,'swp   /   plantilla de ajuste',7)}
${printT(16,31,'a4   /   escala 1:1   /   revisión 04   /   cotas en mm')}
${printT(16,49,'01    frontal 144 × 41     ·     vanos 52 × 31     ·     puente 22')}
${g('translate(33 58)',profile(true))}
${printT(16,111,'las cruces exteriores indican los ejes. las interiores marcan el centro de cada vano.',3.3)}
${printT(16,132,'02    patilla de referencia     ·     longitud proyectada 140')}
${line('M35 142H95L135 145Q150 145 158 151L175 164V171L155 160Q150 156 135 156H35Z','#111',.25)}
${line('M38 144H92V154H38Z M40 145H90V153H40Z','#333',.18,'none','1 .7')}
${printT(16,185,'trazo discontinuo     /     cavidad 54 × 10 y bloque de prueba 50 × 8')}
${printT(16,204,'03    apoyos de prueba     /     diámetros de 10, 12 y 14')}
${rep(3,i=>`<circle cx="${50+i*55}" cy="218" r="${5+i}" fill="none" stroke="black" stroke-width=".22"/>`)}
${printT(16,243,'imprime al 100 % sin ajustar a página. mide entre los extremos de la barra.')}
${line('M55 259H155','#111',.28)+rep(101,i=>line('M'+(55+i)+' 259v-'+(i%10===0?6:i%5===0?4:2),'#111',.15))}
${printT(54,266,'0')+printT(150,266,'100 mm')}
${printT(16,283,'maqueta de papel. no usar para mecanizado, corte de lentes ni ajuste clínico.',3.5)}
</svg>`
writeFileSync(dest+'ajuste.svg',template)
function pdf(src,out){
 run('rsvg-convert',['-f','pdf','-o',out,src])
 return out
}
pdf(dest+'ajuste.svg',dest+'ajuste.pdf')
function photo(name,caption){
 const data=readFileSync(dir+name+'.png').toString('base64')
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1440" height="960"><rect width="1440" height="960" fill="#161615"/><image x="60" width="1320" height="880" xlink:href="data:image/png;base64,${data}"/>${t(61,928,caption,24)}${t(1375,927,'render conceptual    /    sin escala',19,yellow,'end')}</svg>`
 writeFileSync(tmp+name+'.svg',svg)
 return pdf(tmp+name+'.svg',tmp+name+'.pdf')
}
const moduleWidth=13.2, moduleLength=16.6
const interference=moduleWidth-cavity[1]
assert.equal(interference.toFixed(1),'3.2')
const pitch=20, y0=465
const bayHeight=cavity[1]*pitch, pcbHeight=moduleWidth*pitch, pcbWidth=moduleLength*pitch
page('patilla · interferencia mecánica','ensayo dimensional   /   módulo plano',
 rect(78,325,744,280,48,'url(#body)')+
 rect(108,y0-bayHeight/2,682,bayHeight,23,'#161614')+
 rect(247,y0-pcbHeight/2,pcbWidth,pcbHeight,3,'#494a42',white)+
 rect(263,382,204,165,6,steel)+
 rep(8,i=>line('M'+(487+i*10)+' 395v133','#d0b384',3))+
 rep(2,i=>rect(247,333+232*i,pcbWidth,interference*pitch/2,0,yellow,yellow))+
 line('M107 365H805M107 565H805',yellow,1,'none','6 4')+
 dim(247,579,259,323,'16,6')+
 vertical(333,597,195,237,'13,2')+vertical(365,565,861,800,'10')+
 t(450,689,'esp32-c3-mini-1    /    16,6 × 13,2 × 2,4',24,white,'middle')+
 t(450,738,'1,6 de invasión por lado al centrar el módulo',20,yellow,'middle')+
 info(940,282,'1','conservar el perfil','buscar una solución más estrecha')+
 info(940,428,'2','revisar la carcasa','17,2 de alto con paredes de 2')+
 t(988,492,'antes de añadir holguras.',18,grey)+
 info(940,606,'3','validar con maqueta','comprobar antena, flex y bisagra')+
 t(988,670,'antes de fijar la sección.',18,grey),
 'referencia dimensional de espressif, ficha esp32-c3-mini-1 v2.3. el rectángulo representa el módulo sin placa base.')
page('gafas, estuche y app','funciones propuestas   /   concepto 05',
 g('translate(115 287) scale(.93)',profile(false))+
 line('M250 295L399 249H534 M120 295L208 249H362',grey,12)+
 circle(347,265,12,steel,yellow)+rect(292,273,22,7,3,yellow,yellow)+
 rect(520,249,400,141,47,'url(#body)')+rect(540,261,360,97,38,'#302e2c')+
 rect(776,355,85,27,9,'#141414')+line('M786 368h12l3 -8 6 16 6 -12 5 4h29',yellow,2)+
 rect(1125,202,136,224,25,'url(#body)')+rect(1134,212,118,204,19,'#212220')+
 rep(3,i=>rect(1145,268+42*i,96,32,12,'#333431')+circle(1162,284+42*i,6,i===0?yellow:grey))+
 t(1150,247,'swp',20)+
 line('M419 321H491 M947 321H1090',yellow,2,'none','6 7')+
 info(80,498,'1','gafas','rueda para elegir el perfil')+
 info(536,498,'2','estuche','pantalla y módulos de prueba')+
 info(976,498,'3','app propia','configuración y permisos')+
 t(128,573,'botón para dictar al pc',18,grey)+t(584,573,'infrarrojo, nfc y sensores',18,grey)+t(1024,573,'revisión del texto dictado',18,grey)+
 line('M83 656H1355','#68645e')+
 t(84,728,'girar para elegir    /    pulsar para confirmar    /    mantener para dictar',29,yellow)+
 t(84,790,'probar los controles con una maqueta desconectada antes de repartir electrónica y batería.',21),
 'la sincronía óptica conserva prioridad. las herramientas son opcionales y su consumo sigue sin medir.')
const pages=sections.map(n=>pdf(dest+n+'.svg',tmp+'m'+n+'.pdf'))
pages.unshift(photo('conjunto','swp    /    montaje por subconjuntos'))
pages.splice(4,0,photo('bisagra','swp    /    articulación y control'))
pages.splice(7,0,photo('multiherramienta','swp    /    concepto 05 · gafas y estuche'))
run('pdfunite',[...pages,dest+'ajuste.pdf',dest+'construccion.pdf'])
