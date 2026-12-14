import { spawnSync } from "node:child_process";
import process from "node:process";

console.log("Map readiness report uses Studio smoke:");
console.log("1. Runs scripts/studio-smoke.mjs");
console.log("2. Loads each of the 12 generated map models");
console.log("3. Audits 12 spawns, 3 zones, floor, landmark, and 700-part budget");

const smoke = spawnSync("node", ["scripts/studio-smoke.mjs"], { stdio: "inherit" });
if (smoke.status !== 0) {
	process.exit(smoke.status ?? 1);
}
