// Cross-platform verification gate. Usage: node scripts/verify.mjs
import { spawnSync } from "node:child_process";
import { mkdirSync } from "node:fs";

mkdirSync("build", { recursive: true });

const steps = [
  ["Build", "rojo", ["build", "default.project.json", "-o", "build/verify.rbxlx"]],
  ["Format", "stylua", ["--check", "src", "tests"]],
  ["Lint", "selene", ["src", "tests"]],
  ["Tests", "lune", ["run", "tests/run"]],
];

let failed = false;

for (const [name, command, args] of steps) {
  console.log(`\n== ${name} ==`);
  const result = spawnSync(command, args, {
    stdio: "inherit",
  });

  if (result.status !== 0) {
    console.error(`FAILED: ${name} (exit ${result.status ?? "unknown"})`);
    failed = true;
  }
}

if (failed) {
  process.exit(1);
}

console.log("\nVerification passed");
