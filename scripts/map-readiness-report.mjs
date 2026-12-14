import { spawnSync } from "node:child_process";
import process from "node:process";

console.log("Studio map readiness report:");
console.log("- Builds each of the 12 map models from source and audits exact BasePart counts");
console.log("- Audits scripts, collision exemptions, CollisionGroups, MeshPart collision fidelity, and structural collisions");
console.log("- Verifies 12 tagged spawn anchors, 8+ HideableProp/CoverSpot anchors, 3 tagged zone stages, landmark, OOB bounds, and lighting profile");
console.log("- Audits the Lobby shell, SpawnLocation, displays, terminal, exploration corner, lighting, and collision policy");
console.log("The MAP_AUDIT and LOBBY_AUDIT rows below contain the measured counts.");

const smoke = spawnSync("node", ["scripts/studio-smoke.mjs"], { stdio: "inherit" });
if (smoke.status !== 0) {
	process.exit(smoke.status ?? 1);
}
