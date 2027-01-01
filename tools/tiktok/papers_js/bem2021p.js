// BEM 2021 physics. Answers = official correction
{
const i=(a,b)=>`<span style="font-style:normal">${a}</span><sup>${b}</sup>`,h=i('H','+'),cl=i('Cl','−'),ca=i('Ca','2+'),n=x=>`<span style="font-style:normal">${x}</span>`
const T1='التمرين 1 · السؤال ',D='الوضعية الإدماجية · السؤال '
const ball=(x,y,t,tx)=>`<circle cx=${x} cy=${y} r=20 fill=#1971C2 stroke=#14251b stroke-width=4 /><text x=${x} y=${y+11} text-anchor=middle fill=#fff style="font-family:Arial;font-weight:700;font-size:34px">−</text><text x=${tx||x-18} y=${y+62} class=sm>${t}</text>`
const roof=x=>`<path d="M${x-40} 30H${x+40}" stroke=#14251b stroke-width=7 /><path d="M${x} 32V230" stroke=#868E96 stroke-width=4 stroke-dasharray="9 9" />`
const rods=pic(740,320,`${roof(560)}<path d="M560 32L500 220" stroke=#14251b stroke-width=5 />${ball(500,224,'B₁')}<rect x=580 y=206 width=150 height=34 rx=8 fill=#FFD8A8 stroke=#14251b stroke-width=5 /><text x=655 y=234 text-anchor=middle style="font-family:Arial;font-weight:700;font-size:30px">− − −</text><text x=640 y=290 class=sm>A</text>${roof(300)}<path d="M300 32L240 220" stroke=#14251b stroke-width=5 />${ball(240,224,'B₂')}<rect x=36 y=206 width=150 height=34 rx=8 fill=#FFD8A8 stroke=#14251b stroke-width=5 /><text x=111 y=234 text-anchor=middle style="font-family:Arial;font-weight:700;font-size:30px">+ + +</text><text x=96 y=290 class=sm>C</text><path d="M390 20V300" stroke=#CED4DA stroke-width=4 />`)
const inter=pic(740,330,`${roof(300)}${roof(440)}<path d="M300 32L210 220M440 32L530 220" stroke=#14251b stroke-width=5 /><path d="M230 224H510" stroke=#868E96 stroke-width=4 stroke-dasharray="10 8" />${arr(190,224,70,224,CB)}${arr(550,224,670,224,CR)}${ball(210,224,'B₂',192)}${ball(530,224,'B₁',512)}<text x=30 y=190 class=sm fill=#2563EB>F<tspan style="font-size:26px" dy=8>B₁/B₂</tspan></text><text x=590 y=190 class=sm fill=#C2255C>F<tspan style="font-size:26px" dy=8>B₂/B₁</tspan></text>`)
const fuse=(x,y,t,l)=>`<rect x=${x-16} y=${y} width=32 height=72 fill=#fff stroke=#14251b stroke-width=5 /><path d="M${x} ${y}V${y+72}" stroke=#14251b stroke-width=4 /><text x=${l?x-60:x+26} y=${y+48} class=sm>${t}</text>`
const sock=(x,t)=>`<circle cx=${x} cy=330 r=52 fill=#fff stroke=#14251b stroke-width=5 /><circle cx=${x-22} cy=322 r=8 fill=#14251b /><circle cx=${x+22} cy=322 r=8 fill=#14251b /><path d="M${x} 350V402M${x-26} 402H${x+26}M${x-15} 412H${x+15}" stroke=#157A41 stroke-width=5 />`
const net=pic(740,440,`<text x=4 y=58 class=sm>Ph</text><text x=12 y=118 class=sm>N</text><path d="M56 46H730" stroke=#E03131 stroke-width=6 /><path d="M56 106H730" stroke=#2563EB stroke-width=6 /><rect x=66 y=20 width=70 height=112 fill=#FFFDF6 stroke=#14251b stroke-width=4 stroke-dasharray="9 7" /><path d="M66 46H82L118 30M124 46H136M66 106H82L118 90M124 106H136" stroke=#14251b stroke-width=5 fill=none /><path d="M208 106V322" stroke=#2563EB stroke-width=6 /><path d="M252 46V322" stroke=#E03131 stroke-width=6 />${fuse(252,150,'f₁')}${sock(230)}<path d="M400 46V236L380 282M400 290V350H470V320" stroke=#E03131 stroke-width=6 fill=none /><path d="M470 106V250" stroke=#2563EB stroke-width=6 />${fuse(400,140,'f₂',1)}<circle cx=470 cy=285 r=34 fill=#FFF3BF stroke=#14251b stroke-width=5 /><path d="M446 261l48 48M494 261l-48 48" stroke=#14251b stroke-width=5 /><path d="M608 106V322" stroke=#2563EB stroke-width=6 /><path d="M652 46V322" stroke=#E03131 stroke-width=6 />${fuse(652,150,'f₃')}${sock(630)}`)
FULL=paper(2021,'فيزياء',[
[1,T1+1,
['التمرين الأول: روح الملح، يعني حمض كلور الماء.','روح الملح',q('الأفراد الكيميائية في المحلول')],
['فيه ثلاث أفراد: شوارد الهيدروجين، شوارد الكلور، وجزيئات الماء.','ثلاث أفراد',eq(h+' ; '+cl+' ; '+n('H<sub>2</sub>O'))],
['والصيغة الشاردية هي هذي.','الصيغة الشاردية',ban(m('('+h+' + '+cl+')'))]],
[1,T1+2,
['السؤال الثاني: الحمض مع الكلس. المحلول الناتج: كلور الكالسيوم.','الناتج: كلور الكالسيوم',plan('كلور الكالسيوم',m('('+ca+' + 2'+cl+')'),CG)],
['معادلة التفاعل. المتفاعلات: كربونات الكالسيوم صلب، والحمض.','المتفاعلات',eq(n('CaCO<sub>3</sub>')+'<sub>(s)</sub> + 2('+h+' + '+cl+')<sub>(aq)</sub>')],
['النواتج: محلول كلور الكالسيوم، الماء، والغاز.','النواتج',eq('→ ('+ca+' + 2'+cl+')<sub>(aq)</sub>')+eq('+ '+n('H<sub>2</sub>O')+'<sub>(l)</sub> + '+n('CO<sub>2</sub>')+'<sub>(g)</sub>')],
['نكشفو على الغاز برائق الكلس: يتعكر.','رائق الكلس يتعكر',ban('الكشف عن '+m(n('CO<sub>2</sub>'))+' : رائق الكلس يتعكر')]],
[1,T1+'3 و 4',
['السؤال الثالث: ثلاث احتياطات، كي نستعملو الحمض.','ثلاث احتياطات',q('الاحتياطات الأمنية')],
['نستعملو قُفّازات بلاستيكية، ونظارات.','قفازات ونظارات',step(1,'قفازات بلاستيكية')+step(2,'نظارات وقناع واق')],
['ونهويو البلاصة مليح.','تهوية المكان',step(3,'تهوية المكان')],
['السؤال الرابع: الحمض يأثر على المعادن، وما يأثرش على الزجاج والبلاستيك.','الحمض يأثر على المعادن',txt('قوارير زجاج وبلاستيك: لا يؤثر فيها، '+pk('ويؤثر في المعادن'))]],
[2,'التمرين 2 · التجربة 1',
['التمرين الثاني: الكرتين مشحونين بالسالب. واش هي الشحنة تاع القضبان؟','شحنة القضيبين',rods],
['القضيب الأول: صرا تنافر، إذن الشحنة سالبة.','A: تنافر، سالبة',plan('A','سالبة: تنافر مع B₁ السالبة',CB)],
['والقضيب الثاني: صرا تجاذب، إذن الشحنة موجبة.','C: تجاذب، موجبة',plan('C','موجبة: تجاذب مع B₂ السالبة',CR)],
['علاش القفاز؟ البلاستيك عازل: الشحنات ما تروحش للأرض عبر الجسم.','القفاز عازل',txt('القفاز البلاستيكي '+g('عازل')+': يبقى القضيبان مشحونين')]],
[2,'التمرين 2 · التجربة 2',
['مبدأ الفعلين المتبادلين: كل جملة تأثر على الأخرى، بقوتين.','الفعلين المتبادلين',inter],
['القوتين في نفس الوقت، من نفس الطبيعة، وعندهم نفس الحامل.','متزامنان، نفس الحامل',txt('متزامنان، من نفس الطبيعة، لهما نفس الحامل')],
['متساويين في القيمة، ومتعاكسين في الجهة.','متساويان ومتعاكسان',txt('متساويان في القيمة، متعاكسان في الجهة')],
['في الرسم: كل كرة تتدفع لبرا، بنفس الطول.','نفس الطول',ban(m('<span class=v>F</span><sub>A/B</sub> = − <span class=v>F</span><sub>B/A</sub>'))]],
[4,D+'1 و 2',
['الوضعية: شبكة كهرباء تاع مطبخ، والقاطع التفاضلي يقطع التيار. علاش؟','علاش يقطع التيار؟',ban('السبب: استقصار في دارة المصباح')],
['السؤال الثاني: الأخطاء، والأخطار تاعهم.','الأخطاء والأخطار',tbl([['الخطأ','الخطر'],['استقصار في دارة المصباح','حرائق، انقطاع التيار'],[m('f<sub>2</sub>')+' على الحيادي','عدم حماية المصباح، الصعق'],['مربطا المأخذ 1 على الحيادي','الأجهزة لا تشتغل']],42)],
['استقصار في المصباح: خطر الحريق.','استقصار: حريق'],
['الخطأ الثاني: المُنْصَهِرَة مركبة على السلك الحِيادي. المصباح ماشي محمي، وكاين خطر الصعق الكهربائي.','المنصهرة على الحيادي'],
['والمأخذ الأول راه موصول بالحيادي من الجهتين: ما يخدمش.','المأخذ 1 ما يخدمش']],
[4,D+'3 و 4',
['الحلول: ننحيو السلك لي داير الاستقصار.','الحل 1',step(1,'نزع السلك الواصل بين الطور والحيادي')],
['المنصهرة نديروها على سلك الطور.','الحل 2',step(2,m('f<sub>2</sub>')+' على سلك الطور')],
['والمأخذ الأول نربطوه بالطور.','الحل 3',step(3,'ربط المأخذ 1 (جهة '+m('f<sub>1</sub>')+') بالطور')],
['وهذا هو المخطط الصحيح.','المخطط المعدل',net]]])
}
