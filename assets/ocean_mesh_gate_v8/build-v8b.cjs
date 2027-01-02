// Create a separate unpublished V8 lab. No Studio, sync, or network access.
const fs = require("node:fs");
const path = require("node:path");
const read = name => fs.readFileSync(path.join(__dirname, name), "utf8");
const escape = s => s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
let serial = 0;
function item(type, name, children="", source=null) {
  const props = `<string name="Name">${escape(name)}</string>` +
    (source === null ? "" : `<ProtectedString name="Source">${escape(source)}</ProtectedString>`);
  return `<Item class="${type}" referent="RBX${++serial}"><Properties>${props}</Properties>${children}</Item>`;
}
const content = [
  item("Workspace","Workspace",item("Terrain","Terrain")),
  item("ReplicatedStorage","ReplicatedStorage",
    item("ModuleScript","OceanWaveField","",read("../ocean_mesh_gate/WaveField.luau"))+
    item("ModuleScript","OceanCandidateField","",read("CandidateField.luau"))),
  item("ServerStorage","ServerStorage",
    item("ModuleScript","OceanGateScene","",read("../ocean_mesh_gate/Scene.luau"))+
    item("ModuleScript","OceanCandidateScene","",read("CandidateScene.luau"))),
  item("ServerScriptService","ServerScriptService",item("Script","OceanCandidateBootstrap","",read("Bootstrap.server.luau"))),
  item("StarterPlayer","StarterPlayer",item("StarterPlayerScripts","StarterPlayerScripts",
    item("LocalScript","OceanContinuousRendererV8B","",read("ContinuousRenderer.V8B.client.luau")))),
].join("");
const xml=`<?xml version="1.0" encoding="utf-8"?><roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" version="4"><External>null</External><External>nil</External>${content}</roblox>`;
const output=path.join(__dirname,"Fishnett-Water-Highlights-V8B.rbxlx");
fs.writeFileSync(output,xml,"utf8");
console.log(output);
