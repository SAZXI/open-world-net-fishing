// Produce the temporary Studio-only Lab 04 copy. Never writes to Lab 04.
const fs = require("node:fs");
const path = require("node:path");
let source = fs.readFileSync(path.join(__dirname,"../fluid_kinematics_lab_04/MotionLab.client.luau"),"utf8");
function replaceOnce(from,to) {
  if (!source.includes(from)) throw new Error("Lab 04 hook anchor missing: "+from);
  source=source.replace(from,to);
}
replaceOnce("local function cameraView()","local function cameraView()\n\tif script:GetAttribute(\"ExternalCamera\")==true then\n\t\tif gui:GetAttribute(\"RequestedView\")~=view then gui:SetAttribute(\"RequestedView\",view) end\n\t\treturn\n\tend");
replaceOnce("local function refresh()","local function refresh()\n\tgui:SetAttribute(\"LabPaused\",paused)\n\tgui:SetAttribute(\"LabTracing\",tracing)");
replaceOnce("action(); cameraView(); refresh()","action(); cameraView(); if label==\"Grazing\" or label==\"Side\" or label==\"Overhead\" then gui:SetAttribute(\"RequestedView\",view); gui:SetAttribute(\"ViewRequestSerial\",(gui:GetAttribute(\"ViewRequestSerial\") or 0)+1) end; refresh()");
replaceOnce("if validating then return end","if validating or script:GetAttribute(\"LabActive\")==false then return end");
process.stdout.write(source);
