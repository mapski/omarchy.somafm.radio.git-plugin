// Run the marketplace's analysis on local files without submitting anything.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { resolve, join } from "node:path";
import { pathToFileURL, fileURLToPath } from "node:url";
import { execFileSync } from "node:child_process";
const upstream = process.argv[2];
const pinned = "f0a79b40528187691c00a34b162ed019f65b948c";
if (!upstream) throw Error("Pass the path to the local Omarchy marketplace checkout.");
// Check the exact Git tree of the scripts that will be loaded, including local edits.
const git = (...args) => execFileSync("git", ["-C",upstream,...args], {encoding:"utf8"}).trim();
git("diff","--exit-code",pinned,"--","scripts");
if (git("ls-files","--others","--exclude-standard","--","scripts")) throw Error("Unexpected untracked scripts");
const load = name => import(pathToFileURL(resolve(upstream, "scripts", name)));
const { detectUnsafeRemoteExecution, detectElevatedCapabilities } = await load("security-baseline-analysis.mjs");
const { securityBaselineOutcome, securityBaselineVersion } = await load("security-baseline-policy.mjs");
const root = fileURLToPath(new URL("../",import.meta.url));
const entryPoints = Object.values(JSON.parse(readFileSync(join(root, "manifest.json"), "utf8")).entryPoints);
const files = [];
function scan(folder="") {
  for (const ent of readdirSync(join(root,folder), {withFileTypes:true})) {
    if (ent.name === ".git" || ent.name === "__pycache__") continue;
    const path = join(folder,ent.name);
    if (ent.isDirectory()) { scan(path); continue; }
    if (!ent.isFile()) throw Error("Unsupported entry: " + path);
    const data = readFileSync(join(root,path));
    const binary = data.includes(0);
    const mode = (statSync(join(root,path)).mode & 0o111) ? "100755" : "100644";
    files.push({path,mode,binary,content:binary ? "" : data.toString("utf8"),entryPoint:entryPoints.includes(path)});
  }
}
scan();
const findings = detectUnsafeRemoteExecution(files);
const capabilities = detectElevatedCapabilities(files);
const outcome = securityBaselineOutcome(findings,capabilities);
console.log(JSON.stringify({version:securityBaselineVersion,outcome,findings,capabilities},null,2));
if (outcome !== "passed") process.exitCode=1;
