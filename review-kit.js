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
  .letter { position:relative; width:92%; max-width:78px; aspect-ratio:1; margin:auto;
    filter:drop-shadow(0 4px 4px #9c550c35); }
  .letter::before { content:""; position:absolute; inset:19% 0 0; border-radius:9%;
    background:linear-gradient(#fff7df,#e3a550); clip-path:polygon(0 36%,50% 0,100% 36%,100% 100%,0 100%); }
  .heart { position:absolute; left:30%; top:28%; width:41%; height:41%; transform:rotate(-45deg);
    background:#ffb20e; box-shadow:-2px 2px 4px #d47400; }
  .heart::before,.heart::after { content:""; position:absolute; inset:0; border-radius:50%;
    background:radial-gradient(at 38% 18%,#fff6ad,#ffc620 45%,#ffb20e 71%); }
  .heart::before { top:-50%; bottom:50% }
  .heart::after { left:50%; right:-50% }
  .fold { position:absolute; inset:47% 0 0; border-radius:6px; clip-path:polygon(0 0,50% 52%,100% 0,100% 100%,0 100%);
    background:linear-gradient(35deg,#fff4dc 48%,#dca967 50%,#fffbf3 55%); }
  .fold::after { content:""; position:absolute; inset:0; clip-path:polygon(0 100%,50% 33%,100% 100%);
    background:linear-gradient(#fff,#ffe6bd); }
  .body { text-align:center; min-width:0; overflow-wrap:anywhere }
  strong { font-size:clamp(14px,4.1vw,18px); line-height:1.22; display:block }
  .stars { display:flex; justify-content:center; align-items:center; padding:5px 0 7px; gap:5% }
  i { position:relative; width:13%; max-width:29px; aspect-ratio:1; filter:drop-shadow(0 2px 1px #d6780040) }
  i::before { content:""; position:absolute; inset:0;
    clip-path:polygon(50% 0,65% 32%,100% 38%,74% 63%,80% 98%,50% 81%,20% 98%,26% 63%,0 38%,35% 32%);
    background:radial-gradient(at 36% 25%,#fff7ad,transparent 33%),conic-gradient(from 25deg,#ffd441,#ffae00,#df7900,#ffbe10,#ffdf50,#ffd441); }
  i+i::after { content:"✦"; position:absolute; left:-36%; top:-14%; font:11px sans-serif; color:#ffc14a; text-shadow:0 0 4px #fff; }
  button { font:inherit; cursor:pointer; border:none; color:inherit; -webkit-tap-highlight-color:transparent }
  .close { position:absolute; top:0; right:0; width:40px; height:40px; padding:0; background:none; color:#976427; font-size:24px }
  .rate { width:100%; min-height:40px; padding:7px 9px; font-size:clamp(13px,3.8vw,17px); font-weight:700;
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
  <div class="letter" aria-hidden="true"><div class="heart"></div><div class="fold"></div></div>
  <div class="body">
    <strong></strong>
    <div class="stars" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i></div>
    <button type="button" class="rate"></button>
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
  let stopped = false;
  let timer;
  function hide() {
    stopped = true;
    host.hidden = true;
    clearTimeout(timer);
  }
  dismiss.onclick = () => {
    hide();
    native.dismiss().catch(console.error);
  };
  rate.onclick = async () => {
    rate.disabled = true;
    error.hidden = true;
    clearTimeout(timer);
    try {
      if ((await native.openReview()).opened) return hide();
    } catch (reason) { console.error(reason); }
    error.textContent = failure;
    error.hidden = false;
    rate.disabled = false;
  };
  const ready = native.status().catch(() => null);
  async function showWhenDue() {
    const state = await ready;
    if (stopped || !state?.enabled || state.dismissed || state.opened) return;
    const remaining = state.first + 3 * 86400000 - Date.now();
    if (remaining <= 0) host.hidden = false;
    else setTimeout(showWhenDue, Math.min(remaining, 3 * 86400000));
  }
  void showWhenDue();
  return async function completed(ids) {
    const state = await ready;
    if (!state?.enabled || state.opened || !ids.length) return;
    const key = state.key + ".milestones";
    try {
      const seen = new Set(JSON.parse(localStorage.getItem(key) || "[]"));
      for (const id of ids) {
        if (seen.size >= 5) break;
        seen.add(String(id));
      }
      localStorage.setItem(key, JSON.stringify([...seen]));
      if (seen.size < 5 || state.dismissed || stopped) return;
    } catch { return; }
    clearTimeout(timer);
    timer = setTimeout(() => {
      if (stopped || rate.disabled || document.hidden || document.querySelector("dialog[open]") ||
          document.activeElement?.matches("input,textarea,[contenteditable=true]")) return;
      native.requestRating().catch(console.error);
    }, 2000);
  };
}
