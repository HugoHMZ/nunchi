// Nunchi desktop patches, applied to an unpacked official dist-electron folder.
// Each patch must match exactly once, so an upstream change fails the build instead of shipping.
import * as NodeFS from "node:fs";
import * as NodePath from "node:path";

const dir = process.argv[2];
if (!dir) throw new Error("usage: patch-desktop.mjs <dist-electron dir>");

function patch(file, edit) {
  const path = NodePath.join(dir, file);
  const before = NodeFS.readFileSync(path, "utf8");
  const after = edit(before);
  if (after === before) throw new Error(`${file}: patch changed nothing`);
  NodeFS.writeFileSync(path, after);
  console.log(`patched ${file}`);
}

function replaceOnce(text, from, to, file) {
  const count = text.split(from).length - 1;
  if (count !== 1)
    throw new Error(`${file}: expected 1 match for ${JSON.stringify(from)}, found ${count}`);
  return text.replace(from, to);
}

// Own data folder (~/.nunchi) and no auto-update, set before anything else loads.
patch("boot.cjs", (text) =>
  [
    "process.env.T3CODE_HOME = require('node:path').join(require('node:os').homedir(), '.nunchi');",
    "process.env.T3CODE_DISABLE_AUTO_UPDATE = 'true';",
    text,
  ].join("\n"),
);

// Own Electron userData folder and app name, so nothing is shared with the official app.
patch("main.cjs", (text) => {
  let next = replaceOnce(text, 'current: "t3code-v2"', 'current: "nunchi"', "main.cjs");
  next = replaceOnce(
    next,
    "yield* electronApp.setName(`${environment.branding.baseName} ${environment.branding.stageLabel}`);",
    'yield* electronApp.setName("Nunchi");',
    "main.cjs",
  );
  return next;
});
