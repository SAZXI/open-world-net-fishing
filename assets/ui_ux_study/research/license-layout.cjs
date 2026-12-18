// Source-level geometry review. Coordinates are unscaled offsets, not rendered pixels.
const fs = require("node:fs");
const path = require("node:path");

function inspect(source) {
  function block(name) {
    const start = source.indexOf(name + ' = Instance.new("Text');
    const end = source.indexOf(name + ".Parent =", start);
    if (start < 0 || end < 0) throw new Error("Cannot locate " + name);
    return source.slice(start, end);
  }
  function offsets(name) {
    const body = block(name);
    const position = body.match(/\.Position = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
    const size = body.match(/\.Size = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
    if (!position || !size) throw new Error("Review geometry syntax for " + name);
    return { x: +position[1], y: +position[2], width: +size[1], height: +size[2] };
  }
  const pill = offsets("pillBtn");
  const rank = offsets("rankLabel");
  const xpBody = block("xpLabel");
  const xpPosition = xpBody.match(/\.Position = UDim2\.new\(1,\s*-(\d+),\s*0,\s*(\d+)\)/);
  const xpSize = xpBody.match(/\.Size = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
  if (!xpBody.includes("AnchorPoint = Vector2.new(1, 0)") || !xpPosition || !xpSize)
    throw new Error("Review XP label geometry syntax");
  const xp = { x: pill.width - +xpPosition[1] - +xpSize[1], y: +xpPosition[2],
    width: +xpSize[1], height: +xpSize[2] };
  const buttonBody = block("rebirthButton");
  const buttonSize = buttonBody.match(/\.Size = UDim2\.new\(1,\s*-(\d+),\s*0,\s*(\d+)\)/);
  if (!buttonSize) throw new Error("Review rebirth button geometry syntax");
  const popover = source.match(/popoverFrame\.Size = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
  if (!popover) throw new Error("Review popover geometry syntax");
  const button = { width: +popover[1] - +buttonSize[1], height: +buttonSize[2] };
  const overlap = { width: Math.max(0, Math.min(rank.x + rank.width, xp.x + xp.width) - Math.max(rank.x, xp.x)),
    height: Math.max(0, Math.min(rank.y + rank.height, xp.y + xp.height) - Math.max(rank.y, xp.y)) };
  return { pill, rank, xp, button, overlap };
}
function readSource() {
  return fs.readFileSync(path.resolve(__dirname,
    "../../../src/StarterPlayer/StarterPlayerScripts/Economy/LicenseUiController.luau"), "utf8");
}
if (require.main === module) {
  console.log(JSON.stringify(inspect(readSource()), null, 2));
  console.log("Static offsets only. Verify actual scaling, text bounds and input in Studio.");
}
module.exports = { inspect, readSource };
