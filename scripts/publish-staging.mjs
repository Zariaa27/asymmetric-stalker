// Staging-only Roblox Open Cloud place publisher. Never prints the API key.
import { readFileSync, existsSync } from "node:fs";
import { join } from "node:path";
import process from "node:process";

// Staging target: universe 10787420710 ("AsymetricStalker").
const STAGING_PLACE_ID = "95468650652970";
const placeFile = join(process.cwd(), "build", "staging.rbxlx");
const envFile = join(process.cwd(), ".env");

if (!existsSync(placeFile)) {
  console.error("Missing build/staging.rbxlx; build with Rojo first.");
  process.exit(1);
}
if (!existsSync(envFile)) {
  console.error("Missing root .env; API key was not found.");
  process.exit(1);
}

const envText = readFileSync(envFile, "utf8");
const match = envText.match(/^\s*ROBLOX_OPEN_CLOUD_API_KEY\s*=\s*(.*?)\s*$/m);
const apiKey = match?.[1]?.replace(/^['"]|['"]$/g, "");
if (!apiKey) {
  console.error("ROBLOX_OPEN_CLOUD_API_KEY is missing from .env.");
  process.exit(1);
}

const file = readFileSync(placeFile);
const form = new FormData();
form.set("request", JSON.stringify({ assetId: Number(STAGING_PLACE_ID), assetType: "Place", published: true }));
form.set("fileContent", new Blob([file], { type: "application/xml" }), "staging.rbxlx");

const upload = await fetch(`https://apis.roblox.com/assets/v1/assets/${STAGING_PLACE_ID}`, {
  method: "PATCH",
  headers: { "x-api-key": apiKey },
  body: form,
});
const uploadText = await upload.text();
if (!upload.ok) {
  console.error(`Staging upload failed (HTTP ${upload.status}). Roblox response: ${uploadText.slice(0, 1200)}`);
  process.exit(1);
}

let operation;
try {
  operation = JSON.parse(uploadText);
} catch {
  console.error(`Unexpected staging upload response (HTTP ${upload.status}).`);
  process.exit(1);
}
if (typeof operation.path !== "string") {
  console.error("Roblox accepted no operation path; refusing to claim publish success.");
  process.exit(1);
}

const operationUrl = `https://apis.roblox.com/assets/v1/${operation.path}`;
for (let attempt = 1; attempt <= 40; attempt += 1) {
  const status = await fetch(operationUrl, { headers: { "x-api-key": apiKey } });
  const bodyText = await status.text();
  if (!status.ok) {
    console.error(`Operation status failed (HTTP ${status.status}): ${bodyText.slice(0, 1200)}`);
    process.exit(1);
  }
  const body = JSON.parse(bodyText);
  if (body.done === true) {
    if (body.error) {
      console.error(`Staging publish operation failed: ${JSON.stringify(body.error).slice(0, 1200)}`);
      process.exit(1);
    }
    console.log(JSON.stringify({
      status: "PUBLISHED_TO_STAGING",
      placeId: STAGING_PLACE_ID,
      revisionId: body.response?.revisionId ?? null,
      isPublished: body.response?.isPublished ?? false,
    }));
    if (body.response?.isPublished !== true) {
      process.exit(1);
    }
    process.exit(0);
  }
  await new Promise((resolve) => setTimeout(resolve, 1500));
}

console.error("Staging publish operation did not complete before timeout.");
process.exit(1);
