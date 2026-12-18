const clampComp = x => Math.max(0, Math.min(1, x));
function keyComp(rgb, threshold, softness) {
  const excess = rgb[1] - Math.max(rgb[0], rgb[2]);
  return 1 - clampComp((excess - threshold) / softness);
}
function toLinearComp(x) {
  return x <= .04045 ? x / 12.92 : Math.pow((x + .055) / 1.055, 2.4);
}
function toDisplayComp(x) {
  return x <= .0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1/2.4) - .055;
}
function overComp(fg, bg, alpha, linear) {
  return fg.map((c,i) => linear
    ? toDisplayComp(toLinearComp(c)*alpha + toLinearComp(bg[i])*(1-alpha))
    : c*alpha + bg[i]*(1-alpha));
}
function smoothComp(lo, hi, x) {
  const t = clampComp((x-lo)/(hi-lo));
  return t*t*(3-2*t);
}
function plateComp(x,y) {
  const head = Math.hypot((x-.5)/.115,(y-.30)/.19);
  const body = Math.hypot((x-.5)/.235,(y-.80)/.34);
  const a = 1 - smoothComp(.94,1.06,Math.min(head,body));
  const bg = [.06,.72,.12];
  const fg = head < 1 ? [.82,.49,.27] : [.73,.25,.12];
  return fg.map((c,i) => c*a + bg[i]*(1-a));
}
function backgroundComp(x,y) {
  const hill = .70 + .06*Math.sin(x*13) + .03*Math.sin(x*24);
  return y > hill ? [.13,.36,.41] : [.22+.22*y,.45+.20*y,.70+.12*y];
}
if (typeof module !== "undefined" && module.exports) {
  module.exports = { keyComp, overComp, toLinearComp, toDisplayComp, plateComp, backgroundComp };
}
if (typeof document !== "undefined") {
  const el = id => document.getElementById(id);
  const canvas = el("comp"), ctx = canvas.getContext("2d");
  function renderComp() {
    const image = ctx.createImageData(canvas.width, canvas.height);
    const threshold = +el("threshold").value, softness = +el("soft").value;
    const spill = +el("spill").value, view = el("view").value;
    for (let y=0; y<canvas.height; y++) for (let x=0; x<canvas.width; x++) {
      const nx = x/canvas.width, ny = y/canvas.height;
      const plate = plateComp(nx,ny), bg = backgroundComp(nx,ny);
      const a = keyComp(plate,threshold,softness);
      const fg = plate.slice();
      fg[1] -= spill * (1-a) * Math.max(0,fg[1]-Math.max(fg[0],fg[2]));
      const rgb = view === "plate" ? plate : view === "matte" ? [a,a,a]
        : overComp(fg,bg,a,el("linear").checked);
      const index = 4*(y*canvas.width+x);
      for (let c=0; c<3; c++) image.data[index+c] = Math.round(clampComp(rgb[c])*255);
      image.data[index+3] = 255;
    }
    ctx.putImageData(image,0,0);
    ["threshold","soft","spill"].forEach(id => { el(id+"Out").textContent = el(id).value; });
  }
  document.querySelectorAll("input,select").forEach(el => el.addEventListener("input",renderComp));
  renderComp();
}
