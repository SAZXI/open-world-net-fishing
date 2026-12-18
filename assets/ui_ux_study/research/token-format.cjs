// Teaching subset of DTCG 2025.10. Supports whole-token aliases, opaque sRGB and dimensions.
const fs = require("node:fs");
const path = require("node:path");

function compile(document) {
  const tokens = new Map();
  function visit(group, segments, inheritedType) {
    if (!group || typeof group !== "object" || Array.isArray(group)) throw new Error("Expected a group or token");
    if ("$extends" in group || "$ref" in group) throw new Error("Group extension and JSON Pointer references are outside this exercise");
    const type = group.$type || inheritedType;
    if ("$value" in group) {
      if (Object.keys(group).some(key => !key.startsWith("$"))) throw new Error("A token cannot contain child tokens");
      tokens.set(segments.join("."), { type, explicitType: group.$type, value: group.$value });
      return;
    }
    for (const [key, value] of Object.entries(group)) {
      if (key.startsWith("$")) continue;
      if (!key || /[{}.]/.test(key)) throw new Error("Invalid token name: " + key);
      visit(value, [...segments, key], type);
    }
  }
  visit(document, [], undefined);
  const resolved = new Map();
  function resolve(name, stack = new Set()) {
    if (resolved.has(name)) return resolved.get(name);
    if (stack.has(name)) throw new Error("Circular reference: " + name);
    const token = tokens.get(name);
    if (!token) throw new Error("Missing token: " + name);
    const next = new Set(stack).add(name);
    const alias = typeof token.value === "string" && token.value.match(/^\{([^{}]+)\}$/);
    let result;
    if (alias) {
      result = resolve(alias[1], next);
      if (token.explicitType && token.explicitType !== result.type) throw new Error("Type mismatch: " + name);
    } else {
      const { type, value } = token;
      let css;
      if (type === "color" && value && value.colorSpace === "srgb" && Array.isArray(value.components) &&
          value.components.length === 3 && value.components.every(n => Number.isFinite(n) && n >= 0 && n <= 1) &&
          (value.alpha === undefined || value.alpha === 1)) {
        css = "#" + value.components.map(n => Math.round(n * 255).toString(16).padStart(2, "0")).join("");
      } else if (type === "dimension" && value && Number.isFinite(value.value) && ["px", "rem"].includes(value.unit)) {
        css = `${value.value}${value.unit}`;
      } else throw new Error("Unsupported or invalid value: " + name);
      result = { type, css };
    }
    resolved.set(name, result);
    return result;
  }
  const declarations = [];
  const names = new Set();
  for (const [name, token] of tokens) {
    const cssName = "--" + name.replaceAll(".", "-");
    if (!/^--[a-zA-Z0-9_-]+$/.test(cssName) || names.has(cssName)) throw new Error("Invalid or duplicate CSS name: " + cssName);
    names.add(cssName);
    const result = resolve(name);
    const alias = typeof token.value === "string" && token.value.match(/^\{([^{}]+)\}$/);
    const value = alias ? `var(--${alias[1].replaceAll(".", "-")})` : result.css;
    declarations.push(`  ${cssName}: ${value};`);
  }
  return ":root {\n" + declarations.join("\n") + "\n}\n";
}

if (require.main === module) {
  try {
    const file = process.argv[2] || path.join(__dirname, "design-tokens.example.json");
    process.stdout.write(compile(JSON.parse(fs.readFileSync(file, "utf8"))));
  } catch (error) { process.stderr.write(error.message + "\n"); process.exitCode = 1; }
}
module.exports = { compile };
