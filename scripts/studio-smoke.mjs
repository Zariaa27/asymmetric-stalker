// Headless Roblox Studio integration smoke test.
// Builds a fresh local place, runs tests/studio/Smoke.luau, and fails unless the
// STUDIO_SMOKE_OK marker is present. Usage: node scripts/studio-smoke.mjs
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync } from "node:fs";
import { join, resolve } from "node:path";
import process from "node:process";

const root = process.cwd();
const buildDir = join(root, "build");
const placePath = join(buildDir, "studio-smoke.rbxlx");
const scriptPath = join(root, "tests", "studio", "Smoke.luau");
const logPath = join(buildDir, "studio-smoke.log");

mkdirSync(buildDir, { recursive: true });
rmSync(logPath, { force: true });

const build = spawnSync("rojo", ["build", "default.project.json", "-o", placePath], {
  stdio: "inherit",
});

if (build.status !== 0) {
  console.error("FAILED: Rojo build");
  process.exit(1);
}

function findStudio() {
  if (process.platform === "win32") {
    const versions = join(process.env.LOCALAPPDATA ?? "", "Roblox", "Versions");
    if (!existsSync(versions)) {
      return null;
    }

    const matches = [];
    for (const entry of readdirSync(versions)) {
      const executable = join(versions, entry, "RobloxStudioBeta.exe");
      if (existsSync(executable)) {
        matches.push({ executable, modified: statSync(executable).mtimeMs });
      }
    }

    matches.sort((a, b) => b.modified - a.modified);
    return matches[0]?.executable ?? null;
  }

  if (process.platform === "darwin") {
    const executable = "/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio";
    return existsSync(executable) ? executable : null;
  }

  return null;
}

const studio = findStudio();
if (studio === null) {
  console.error("FAILED: Roblox Studio executable not found");
  process.exit(1);
}

console.log(`\n== Studio smoke ==\n${studio}`);

const result = spawnSync(
  studio,
  [
    "--task",
    "RunScript",
    "--localPlaceFile",
    resolve(placePath),
    "--runScriptFile",
    resolve(scriptPath),
    "--outputFile",
    resolve(logPath),
    "--quitAfterExecution",
  ],
  {
    stdio: "ignore",
    timeout: 180_000,
  }
);

if (existsSync(logPath)) {
  console.log(readFileSync(logPath, "utf8"));
}

if (result.error) {
  console.error(`FAILED: Studio did not finish: ${result.error.message}`);
  process.exit(1);
}

const output = existsSync(logPath) ? readFileSync(logPath, "utf8") : "";
const lines = output.split(/\r?\n/).map((line) => line.trim());
const failure = lines.find((line) => line.startsWith("STUDIO_SMOKE_FAIL"));

if (failure !== undefined || !lines.includes("STUDIO_SMOKE_OK")) {
  console.error(`FAILED: ${failure ?? "STUDIO_SMOKE_OK marker missing"}`);
  process.exit(1);
}

console.log("Studio smoke passed");
