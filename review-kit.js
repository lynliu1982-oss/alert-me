const strings = {
  en: ["Your support means a lot", "Rate on the App Store", "Close", "Couldn’t open the App Store. Try again."],
  zh: ["您的支持是我的动力", "去 App Store 评价", "关闭", "暂时无法打开评价页，请稍后再试。"],
  es: ["Tu apoyo significa mucho", "Valorar en el App Store", "Cerrar", "No se pudo abrir el App Store. Inténtalo de nuevo."],
  fr: ["Votre soutien compte", "Noter sur l’App Store", "Fermer", "Impossible d’ouvrir l’App Store. Réessayez."],
  de: ["Deine Unterstützung zählt", "Im App Store bewerten", "Schließen", "App Store konnte nicht geöffnet werden. Bitte erneut versuchen."],
  ja: ["応援ありがとうございます", "App Store で評価する", "閉じる", "App Store を開けませんでした。もう一度お試しください。"],
  pt: ["Seu apoio faz a diferença", "Avaliar na App Store", "Fechar", "Não foi possível abrir a App Store. Tente novamente."],
  ko: ["응원해 주셔서 감사합니다", "App Store에서 평가하기", "닫기", "App Store를 열 수 없습니다. 다시 시도하세요."],
  "zh-Hant": ["您的支持是我的動力", "前往 App Store 評分", "關閉", "暫時無法開啟評分頁面，請稍後再試。"]
};

const markup = `
<style>
  :host { display:block; margin:0 0 12px; font-family:-apple-system,BlinkMacSystemFont,sans-serif; }
  :host([hidden]), [hidden] { display:none !important }
  section { position:relative; display:grid; grid-template-columns:23% minmax(0,1fr);
    gap:4%; align-items:center; padding:14px 32px 13px 12px; color:#431908;
    background:linear-gradient(125deg,#fff2d2,#fffaf0 46%,#ffe9b9);
    border:1px solid #edbb57; border-radius:19px; box-shadow:0 4px 10px #9d650e1c; }
  .letter { width:92%; max-width:78px; aspect-ratio:1; margin:auto; display:block;
    filter:drop-shadow(0 4px 4px #9c550c35); }
  .body { text-align:center; min-width:0; overflow-wrap:anywhere;
    display:flex; flex-direction:column; align-items:center }
  .align { display:grid; width:min-content; max-width:100% }
  strong { font-size:clamp(14px,4.1vw,18px); line-height:1.22; display:block }
  .stars { --star:min(29px,9vw); display:flex; justify-content:center; align-items:center; padding:5px 0 7px; gap:calc(var(--star)*0.34) }
  i { position:relative; flex:none; width:var(--star); aspect-ratio:1; filter:drop-shadow(0 2px 1px #d6780040) }
  i::before { content:""; position:absolute; inset:0;
    clip-path:polygon(50% 0,65% 32%,100% 38%,74% 63%,80% 98%,50% 81%,20% 98%,26% 63%,0 38%,35% 32%);
    background:radial-gradient(at 36% 25%,#fff7ad,transparent 33%),conic-gradient(from 25deg,#ffd441,#ffae00,#df7900,#ffbe10,#ffdf50,#ffd441); }
  i+i::after { content:"✦"; position:absolute; left:-36%; top:-14%; font:11px sans-serif; color:#ffc14a; text-shadow:0 0 4px #fff; }
  button { font:inherit; cursor:pointer; border:none; color:inherit; -webkit-tap-highlight-color:transparent }
  .close { position:absolute; top:0; right:0; width:40px; height:40px; padding:0; background:none; color:#976427; font-size:24px }
  .rate { width:100%; min-width:0; min-height:40px; padding:7px 9px; line-height:1.15; font-size:clamp(13px,3.8vw,17px); font-weight:700;
    border-radius:24px; background:linear-gradient(#ffdf65,#ffc026 44%,#f6a400); border:1px solid #f4a000;
    box-shadow:inset 0 1px 2px #fff9c4,inset 0 -1px 1px white,0 3px 6px #b5620040; }
  .rate:active { transform:scale(.97) }
  small { display:block; margin-top:6px }
  @media (prefers-reduced-motion:no-preference) {
    i+i::after { animation:glint 2.6s ease-in-out 2 }
    i:nth-child(even)::after { animation-delay:.55s }
    @keyframes glint { 50% { opacity:.3; transform:scale(.65) } }
  }
</style>
<section>
  <svg class="letter" viewBox="0 0 78 78" aria-hidden="true">
<path transform="translate(1 77) scale(0.148438 -0.148438)" fill="#e3a550" d="M469 341C469 357 461 370 449 378L278 478C264 486 248 486 234 478L63 378C51 370 43 357 43 341V128C43 105 62 85 85 85H427C450 85 469 105 469 128V341ZM233 249 80 345 234 435C248 443 264 443 278 435L432 345L279 249C265 240 247 240 233 249Z"/>
<path transform="translate(17 47) scale(0.085938 -0.085938)" fill="#ffb508" d="M285 83C269 68 244 68 227 83L225 85C113 186 40 253 43 335C44 372 63 406 93 427C149 465 218 447 256 403C294 447 363 465 419 427C449 406 468 372 469 335C472 253 399 186 287 84L285 83Z"/>
<path transform="translate(7 78) scale(0.125000 -0.125000)" fill="#ffe4a7" d="M427 427H85C62 427 43 407 43 384V128C43 105 62 85 85 85H427C450 85 469 105 469 128V384C469 407 450 427 427 427ZM418 336 279 249C265 240 247 240 233 249L94 336C89 339 85 345 85 351C85 366 101 374 113 367L256 277L399 367C411 374 427 366 427 351C427 345 423 339 418 336Z"/>
</svg>
  <div class="body">
    <strong></strong>
    <div class="align">
      <div class="stars" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i></div>
      <button type="button" class="rate"></button>
    </div>
    <small role="status" hidden></small>
  </div>
  <button type="button" class="close">×</button>
</section>`;

export function attachReviewKit(native, before, locale) {
  const language = /^zh-(Hant|TW|HK)/i.test(locale) ? "zh-Hant" : locale.split("-")[0];
  const [title, label, close, failure] = strings[language] || strings.en;
  const host = document.createElement("div");
  host.hidden = true;
  const root = host.attachShadow({ mode: "open" });
  root.innerHTML = markup;
  before.before(host);
  const rate = root.querySelector(".rate");
  const error = root.querySelector("small");
  root.querySelector("strong").textContent = title;
  rate.textContent = label + "  ›";
  const dismiss = root.querySelector(".close");
  dismiss.setAttribute("aria-label", close);
  dismiss.onclick = () => {
    host.hidden = true;
    native.dismiss().catch(console.error);
  };
  rate.onclick = async () => {
    rate.disabled = true;
    error.hidden = true;
    try {
      if ((await native.openReview()).opened) {
        host.hidden = true;
        return;
      }
    } catch (reason) { console.error(reason); }
    error.textContent = failure;
    error.hidden = false;
    rate.disabled = false;
  };
  native.status().then(state => {
    host.hidden = !state.enabled || state.dismissed || state.opened;
  }).catch(console.error);
}
