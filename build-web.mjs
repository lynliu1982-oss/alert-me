import { readFile, mkdir, writeFile } from "node:fs/promises";
import { build } from "esbuild";

await mkdir("www", { recursive: true });
const html = await readFile("提醒首页-demo.html", "utf8");
await writeFile("www/index.html", html.replace("</head>", '<script src="./notifications.js"></script>\n</head>'));
await build({
  entryPoints: ["notifications.js"],
  outfile: "www/notifications.js",
  bundle: true,
  target: ["safari15", "chrome100"]
});
