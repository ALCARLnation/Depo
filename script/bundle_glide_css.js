#!/usr/bin/env node
const fs = require("fs")
const path = require("path")

const root = path.join("node_modules", "@glideapps", "glide-data-grid", "dist")
const index = fs.readFileSync(path.join(root, "index.css"), "utf8")
const imports = [ ...index.matchAll(/@import\s+"([^"]+)";/g) ].map((m) => m[1])

let out = "/* Bundled Glide Data Grid CSS for Living Estimate grid island */\n"
for (const rel of imports) {
  const filePath = path.join(root, rel)
  out += `\n/* ${rel} */\n${fs.readFileSync(filePath, "utf8")}\n`
}

const dest = path.join("app", "assets", "builds", "glide-data-grid.css")
fs.writeFileSync(dest, out)
console.log(`Wrote ${dest} (${out.length} bytes, ${imports.length} files)`)
