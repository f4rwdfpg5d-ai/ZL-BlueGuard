param(
    [Parameter(Mandatory=$true)][string]$ReportPath
)
$ErrorActionPreference = 'Stop'
$path = (Resolve-Path -LiteralPath $ReportPath).Path
$html = Get-Content -LiteralPath $path -Raw -Encoding UTF8
if ($html -match 'zl-v7-visual-upgrade') {
    Write-Host "[INFO] Animated design already applied: $path" -ForegroundColor Yellow
    exit 0
}
$css = @'

:root{--bg:#050914;--panel:#0b1427;--line:#263b61;--cyan:#5ce7ff;--violet:#9b8cff;--mint:#65f0c1;--amber:#ffd27d;--red:#ff6f91}
html{scroll-behavior:smooth;scroll-padding-top:88px}
body{background:#050914;overflow-x:hidden}
body:before{opacity:.16;background-size:42px 42px;mask-image:linear-gradient(to bottom,black,transparent 92%)}
body:after{content:"";position:fixed;inset:-20%;z-index:-1;pointer-events:none;background:radial-gradient(ellipse at 18% 14%,#1467a94a,transparent 34%),radial-gradient(ellipse at 82% 22%,#673cc044,transparent 30%),radial-gradient(ellipse at 50% 85%,#00a88b20,transparent 35%);filter:blur(22px);animation:aurora 18s ease-in-out infinite alternate}
@keyframes aurora{0%{transform:translate3d(-2%,0,0) scale(1)}100%{transform:translate3d(2%,2%,0) scale(1.08)}}
.wrap{width:min(1320px,94vw)}
.top{position:sticky;top:0;z-index:20;padding:13px 0;background:#070d1be8;backdrop-filter:blur(18px);border-bottom:1px solid #6ceaff28}
.logo{border-radius:15px;box-shadow:0 0 24px #51dcff66,0 0 55px #778bff28;position:relative}
.logo:after{content:"";position:absolute;inset:-5px;border:1px solid #51dcff55;border-radius:19px;animation:logoPulse 3s ease-out infinite}
@keyframes logoPulse{0%{transform:scale(.9);opacity:.9}100%{transform:scale(1.3);opacity:0}}
.live{padding:8px 12px;border:1px solid #46e0a244;border-radius:99px;background:#46e0a20b}
.hero{min-height:390px;padding:60px 0 42px;position:relative}
.hero:before{content:"";position:absolute;inset:20px -3vw 0;border-radius:28px;background:linear-gradient(110deg,#112c4d55,#13112c22 55%,transparent);border:1px solid #6ddfff18;pointer-events:none}
.hero>*{position:relative}
.hero h1{font-size:clamp(42px,6vw,76px);letter-spacing:-3px;text-shadow:0 0 35px #51dcff28}
.eyebrow{display:inline-flex;align-items:center;gap:10px;padding:7px 12px;border:1px solid #51dcff44;border-radius:99px;background:#51dcff0b}
.eyebrow:before{content:"";width:7px;height:7px;background:var(--cyan);border-radius:50%;box-shadow:0 0 14px var(--cyan);animation:pulse 1.5s infinite}
.orb{width:210px;height:210px;background:conic-gradient(from 0deg,transparent 0 10%,var(--cyan),var(--violet),var(--mint),transparent 80%);box-shadow:0 0 80px #51dcff25,0 0 120px #9b8cff18;position:relative}
.orb:after{content:"";position:absolute;inset:-13px;border-radius:50%;border:1px dashed #8adfff55;animation:spin 30s linear infinite}
.orb:before{width:182px;height:182px;background:radial-gradient(circle at 35% 25%,#1d3558,#070e1c 70%);border:1px solid #70dcff55;box-shadow:inset 0 0 35px #51dcff18}
.orb b{font-size:34px;text-shadow:0 0 22px #51dcff88}
.meta .chip{background:#0b1830bb;border-color:#41618a88;transition:.25s}
.meta .chip:hover{border-color:var(--cyan);transform:translateY(-2px);box-shadow:0 6px 24px #51dcff18}
.stats{gap:15px}
.stat{position:relative;overflow:hidden;padding:22px;border-radius:19px;background:linear-gradient(145deg,#132747e8,#091326f2);border-color:#39567e88;box-shadow:0 12px 35px #0004;transition:transform .3s,border-color .3s,box-shadow .3s}
.stat:before{content:"";position:absolute;inset:0 auto 0 0;width:3px;background:linear-gradient(var(--cyan),var(--violet));opacity:.85}
.stat:after{content:"";position:absolute;width:130px;height:130px;right:-70px;top:-80px;border-radius:50%;background:#51dcff20;filter:blur(8px)}
.stat:hover{transform:translateY(-5px);border-color:#67e5ff;box-shadow:0 18px 40px #0006,0 0 24px #51dcff12}
.stat strong{font-size:38px;letter-spacing:-1px}
.section{margin:42px 0 17px}
.section h2{font-size:23px;letter-spacing:-.4px}
.section h2:before{content:"";display:inline-block;width:4px;height:20px;margin-right:11px;vertical-align:-3px;border-radius:5px;background:linear-gradient(var(--cyan),var(--violet));box-shadow:0 0 13px #51dcff88}
.finding,.panel,.data{border-radius:19px;background:linear-gradient(145deg,#111f37ee,#091326f2);border-color:#334d7288;box-shadow:0 12px 35px #0003}
.finding{padding:20px;position:relative;overflow:hidden;transition:transform .28s,border-color .28s,box-shadow .28s}
.finding:after{content:"";position:absolute;inset:0;pointer-events:none;background:linear-gradient(110deg,transparent 15%,#ffffff08 48%,transparent 78%);transform:translateX(-110%);transition:transform .8s}
.finding:hover{transform:translateY(-3px);border-color:#6edfff88;box-shadow:0 18px 42px #0005,0 0 25px #51dcff10}
.finding:hover:after{transform:translateX(110%)}
.finding p{line-height:1.7}
.tag{padding:4px 10px;font-weight:800}
.panel{padding:24px}
.data{transition:border-color .2s}
.data[open]{border-color:#51dcff88}
.data summary{padding:17px 19px;list-style:none}
.data summary::-webkit-details-marker{display:none}
.data summary:after{content:"＋";float:right;color:var(--cyan);font-size:18px}
.data[open] summary:after{content:"－"}
table tr:hover td{background:#51dcff0a}
.actions{margin-top:16px}
.btn{padding:12px 16px;border-radius:12px;background:linear-gradient(135deg,#17395a,#24234a);border-color:#4a75a0;transition:.25s}
.btn:hover{transform:translateY(-2px);box-shadow:0 8px 24px #51dcff20}
.footer{border-top:1px solid #ffffff18;margin-top:45px}
.reveal{opacity:0;transform:translateY(20px);transition:opacity .65s ease,transform .65s ease}
.reveal.visible{opacity:1;transform:translateY(0)}
#zl-progress{position:fixed;top:0;left:0;width:0;height:3px;z-index:50;background:linear-gradient(90deg,var(--cyan),var(--violet),var(--mint));box-shadow:0 0 15px var(--cyan)}
#zl-tools{position:fixed;right:18px;bottom:18px;z-index:30;display:flex;gap:8px;flex-direction:column}
.zl-float{border:1px solid #5ce7ff66;background:#0a1730eF;color:#eaf7ff;border-radius:13px;padding:11px 14px;cursor:pointer;box-shadow:0 8px 28px #0007;backdrop-filter:blur(12px);font-weight:700}
.zl-float:hover{border-color:var(--cyan);box-shadow:0 0 22px #51dcff33}
#zl-toast{position:fixed;left:50%;bottom:22px;transform:translate(-50%,20px);opacity:0;z-index:60;background:#11233e;border:1px solid #51dcff66;border-radius:12px;padding:10px 15px;color:#eaf7ff;transition:.3s;pointer-events:none}
#zl-toast.show{opacity:1;transform:translate(-50%,0)}
@media(max-width:760px){.hero{padding:42px 0 30px}.hero h1{font-size:44px}.orb{width:150px;height:150px}.orb:before{width:128px;height:128px}.stats{grid-template-columns:repeat(2,1fr)}.stat strong{font-size:30px}.top{gap:8px}.live{font-size:9px}}
@media(prefers-reduced-motion:reduce){*,*:before,*:after{animation:none!important;transition:none!important;scroll-behavior:auto!important}.reveal{opacity:1;transform:none}}
@media print{body{background:#fff!important;color:#111!important}body:before,body:after,#zl-progress,#zl-tools{display:none!important}.top{position:static;background:#fff;color:#111}.finding,.panel,.data,.stat{background:#fff!important;color:#111!important;box-shadow:none!important;border:1px solid #aaa!important}.muted,.finding p,.finding small,td,.footer{color:#333!important}.reveal{opacity:1!important;transform:none!important}}

'@
$js = @'

(function(){
  const $=(s,root=document)=>root.querySelector(s);
  const $$=(s,root=document)=>Array.from(root.querySelectorAll(s));
  const toast=(msg)=>{const t=$('#zl-toast');if(!t)return;t.textContent=msg;t.classList.add('show');setTimeout(()=>t.classList.remove('show'),1800)};
  const progress=()=>{const d=document.documentElement;const max=d.scrollHeight-innerHeight;$('#zl-progress').style.width=(max>0?(scrollY/max)*100:0)+'%'};
  addEventListener('scroll',progress,{passive:true});progress();
  const revealTargets=$$('.stat,.finding,.panel,.data,.section,.hero');
  revealTargets.forEach((el,i)=>{el.classList.add('reveal');el.style.transitionDelay=Math.min(i%5,4)*65+'ms'});
  if('IntersectionObserver' in window){
    const io=new IntersectionObserver(entries=>entries.forEach(e=>{if(e.isIntersecting){e.target.classList.add('visible');io.unobserve(e.target)}}),{threshold:.08});
    revealTargets.forEach(el=>io.observe(el));
  }else revealTargets.forEach(el=>el.classList.add('visible'));
  $('#zl-expand')?.addEventListener('click',()=>{
    const items=$$('details.data');const shouldOpen=items.some(x=>!x.open);
    items.forEach(x=>x.open=shouldOpen);
    $('#zl-expand').textContent=shouldOpen?'－ Collapse evidence':'＋ Expand evidence';
    toast(shouldOpen?'Evidence sections expanded':'Evidence sections collapsed');
  });
  $('#zl-top')?.addEventListener('click',()=>scrollTo({top:0,behavior:'smooth'}));
  // Count-up existing summary metrics without changing their final values.
  $$('.stat strong').forEach(el=>{
    const raw=el.textContent.trim();if(!/^\\d+$/.test(raw))return;
    const target=Number(raw);let start=null;const duration=900;
    const tick=t=>{if(start===null)start=t;const p=Math.min(1,(t-start)/duration);el.textContent=Math.round(target*(1-Math.pow(1-p,3)));if(p<1)requestAnimationFrame(tick)};
    requestAnimationFrame(tick);
  });
  // Small keyboard-friendly report helper.
  document.addEventListener('keydown',e=>{if(e.key==='Home'&&e.altKey){e.preventDefault();scrollTo({top:0,behavior:'smooth'})}});
})();

'@
$addon = "`r`n<style id=`"zl-v7-visual-upgrade`">`r`n$css`r`n</style>`r`n"
if ($html -notmatch '(?i)</head>') { throw 'HTML report has no closing </head> tag.' }
$html = [regex]::Replace($html, '(?i)</head>', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $addon + $m.Value }, 1)
$controls = @'
<div id="zl-progress"></div>
<div id="zl-tools">
  <button class="zl-float" id="zl-expand" type="button">＋ Expand evidence</button>
  <button class="zl-float" id="zl-top" type="button">↑ Back to top</button>
</div>
<div id="zl-toast" role="status" aria-live="polite"></div>
'@
$script = "`r`n<script id=`"zl-v7-interactions`">`r`n$js`r`n</script>`r`n"
if ($html -notmatch '(?i)</body>') { throw 'HTML report has no closing </body> tag.' }
$html = [regex]::Replace($html, '(?i)</body>', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $controls + $script + $m.Value }, 1)
$backup = "$path.pre-animated.bak"
Copy-Item -LiteralPath $path -Destination $backup -Force
Set-Content -LiteralPath $path -Value $html -Encoding UTF8
Write-Host "[OK] Animated dashboard applied." -ForegroundColor Green
Write-Host "Report: $path"
Write-Host "Backup: $backup"
try { Start-Process -FilePath $path; Write-Host "[OK] Opened animated HTML report in the default browser." -ForegroundColor Cyan } catch { Write-Warning "Could not auto-open report. Open it manually: $path" }
