(function () {
  "use strict";
  const model=globalThis.WorldStatusStudy, el=id=>document.getElementById(id);
  let state=model.initial(), last=Date.now();
  let lastLabel="", lastExpanded="";
  function setText(id,value) {
    if (el(id).textContent !== value) el(id).textContent=value;
  }
  function render() {
    const width=Number(el("width").value), g=model.geometry(state.layout,width,el("large").checked), d=model.display(state);
    el("scene").style.width=width+"px";
    el("scene").classList.toggle("large",el("large").checked);
    Object.assign(el("pill").style,{width:g.pill.w+"px",height:g.pill.h+"px",fontSize:(state.layout === "current" ? 8 : 13)*(el("large").checked ? 1.5 : 1)+"px"});
    setText("headline",state.layout === "current" ? d.headline+" · "+d.detail : state.layout === "compact" ? (state.phase === "idle" ? "World" : "Event") : d.headline);
    setText("detail",state.layout === "compact" ? (state.phase === "idle" ? "Status ›" : d.time+" ›") : d.detail+" ›");
    el("detail").hidden=state.layout === "current";
    const label=state.phase === "idle" ? "World status: Day, Clear, High tide" : "World status: "+d.name+", "+state.phase;
    if (label !== lastLabel) { el("pill").setAttribute("aria-label",label); lastLabel=label; }
    const expanded=String(state.open);
    if (expanded !== lastExpanded) { el("pill").setAttribute("aria-expanded",expanded); lastExpanded=expanded; }
    el("panel").hidden=!state.open;
    el("panel").style.top=g.panel.y+"px";
    el("panel").style.maxHeight=(373-g.panel.y-8)+"px";
    setText("event-detail",state.phase === "idle" ? "Event: Calm Waters" : "Event: "+d.name+" · "+d.time+" remaining");
    setText("modifiers",state.phase === "active" ? "Modifiers: "+d.summary : "Modifiers: +8% Luck");
    const show=state.toast>0 && !(state.open && state.layout !== "current");
    el("notice").hidden=!show;
    Object.assign(el("notice").style,{left:g.toast.x+"px",width:g.toast.w+"px"});
    setText("notice",d.notice);
    setText("collision",show && state.open && g.overlap
      ? "The current notice overlaps the panel in this estimated geometry."
      : "Notice and panel overlap depends on layout and scene width. Proposed layouts hide the notice while details are open.");
    el("phase").value=state.phase;
  }
  function announce() {
    const d=model.display(state);
    el("announcement").textContent=state.phase === "idle" ? "Calm conditions." : state.phase === "warning" ? d.name+" approaching." : d.name+" active.";
  }
  function send(action) {
    const previous=state, oldPhase=state.phase;
    state=model.update(state,action);
    if (action.type !== "tick" || previous.phase !== state.phase ||
        Math.ceil(previous.remaining) !== Math.ceil(state.remaining) || (previous.toast > 0) !== (state.toast > 0)) render();
    if (state.phase !== oldPhase || action.type === "phase") announce();
  }
  function setPhase(value) { send({type:"phase",value,event:el("event").value}); }
  el("layout").addEventListener("change",()=>send({type:"layout",value:el("layout").value}));
  for (const id of ["width","large"]) el(id).addEventListener("change",render);
  el("phase").addEventListener("change",()=>setPhase(el("phase").value));
  el("event").addEventListener("change",()=>setPhase(state.phase));
  el("pill").addEventListener("click",()=>send({type:"toggle"}));
  function close() { send({type:"close"}); el("pill").focus(); }
  el("close").addEventListener("click",close);
  document.addEventListener("keydown",e=>{ if (e.key === "Escape" && state.open) { e.preventDefault(); close(); } });
  el("replay").addEventListener("click",()=>setPhase(state.phase === "active" ? "active" : "warning"));
  el("reset").addEventListener("click",()=>{
    state=model.initial(); el("layout").value="lines"; el("width").value="665";
    el("event").value="glowtide"; el("large").checked=false; render(); announce();
  });
  setInterval(()=>{ const now=Date.now(), seconds=Math.max(0,(now-last)/1000); last=now;
    if (state.phase !== "idle") send({type:"tick",seconds});
  },250);
  render(); announce();
})();
