import { copyFile, readFile, readdir, mkdir, writeFile } from "node:fs/promises";
import { build } from "esbuild";
import { Script } from "node:vm";

await mkdir("www", { recursive: true });
const introDir = "assets/alertme-onboarding";
const introParts = (await readdir(introDir)).filter(name => name.startsWith("part-")).sort();
if (!introParts.length) throw new Error("Reminder onboarding is missing");
const intro = await Promise.all(introParts.map(name => readFile(introDir + "/" + name, "utf8")));
await writeFile("www/onboarding.html", intro.join("").replace(/\b(?:AlterMe|Alert Me)\b/g, "Reminder"));
for (const page of ["paywall.html", "privacy.html"]) {
  await copyFile("assets/alertme-subscription/" + page, "www/" + page);
}
await copyFile("assets/review-envelope.png", "www/review-envelope.png");
const html = await readFile("提醒首页-demo.html", "utf8");
for (const [, script] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  new Script(script, { filename: "提醒首页-demo.html" });
}
await writeFile("www/index.html", html.replace("</head>", '<script src="./notifications.js"></script>\n</head>'));
await build({
  entryPoints: ["notifications.js"],
  outfile: "www/notifications.js",
  bundle: true,
  target: ["safari15", "chrome100"]
});
