// What pages take and open: a page's full screen with Cra's toast alone over it, and Esc; Ctrl-click on Back; a sign-in window as a
// tab, and from a pinned tab in a Peek, each answering the page that asked; a site that asks to open a kind of link, and its list.
import { go, list, page, pages, picture, real, site, sleep, start, test, until } from "./browser.mjs";

const button = (does) => `<button id=b style="position:fixed;left:20px;top:20px;width:200px;height:80px" onclick="${does}">Ask</button><p id=said style="margin-top:140px">Page</p>`;
Object.assign(pages, {
  "/one": "<title>One</title><p>One</p>",
  "/full": `<title>Full</title>${button("document.documentElement.requestFullscreen()")}`,
  "/keys": `<title>Keys</title>${button("document.documentElement.requestFullscreen().then(() => navigator.keyboard.lock())")}`,
  "/asks": `<title>Asks</title>${button("window.open('/sign', 'sign', 'width=400,height=300')")}<script>onmessage = (e) => { said.textContent = e.data }</script>`,
  "/sign": `<title>Sign</title>${button("opener.postMessage('signed', '*'); window.close()")}`,
  "/mail": `<title>Mail</title>${button("navigator.registerProtocolHandler('mailto', '/compose?%s')")}`,
});

test("taken_test", async () => {
  const ui = await start("--window-size=1200,820");
  const at = async (x, y, over = "main") => ui.eval(`(({ x, y }) => [screenX + x + ${x}, screenY + y + ${y}].map(Math.round).join(" "))(document.querySelector("${over}").getBoundingClientRect())`);
  const open = async (path) => { await real("tap Control_L+t"); await go(ui, path); const p = await page(path); await sleep(500); return p; };
  const says = (text) => ui.eval(`document.querySelector("output")?.textContent === ${JSON.stringify(text)}`);
  const current = () => ui.eval(`document.querySelector("[aria-current=page]")?.textContent.trim() ?? ""`);
  const allow = `(() => { const b = [...document.querySelectorAll("button")].find((e) => e.textContent.trim() === "Allow"); b?.click(); return !!b; })()`;
  const full = (p) => p.eval("!!document.fullscreenElement");

  const one = await open("/one");
  await one.eval(`location.href = "/full"`);
  const film = await page("/full");
  await sleep(500);

  // Ctrl-click on Back: the page before, in a tab in front; this one stays.
  await real("down Control_L");
  await real(`click ${await ui.eval(`(({ x, y, width, height }) => [screenX + x + width / 2, screenY + y + height / 2].map(Math.round).join(" "))(document.querySelector(".nav [aria-label=Back]").getBoundingClientRect())`)}`);
  await real("up Control_L");
  await until("Ctrl-click on Back opens the page before in front", async () => (await current()).includes("One"));
  if (!(await list()).some((t) => t.url === `${site}/full`)) throw new Error("the page itself went back");
  await real("tap Control_L+w");
  await until("and closes", async () => (await current()).includes("Full"));

  await real(`click ${await at(60, 60)}`);
  await until("the page has the screen", () => full(film));
  await until("Cra says the way out", () => says("To exit full screen, press Esc."));
  await until("and shows nothing else", () => ui.eval(`!!document.querySelector(".window.full")`));
  picture("full");
  await real("tap Escape");
  await until("Esc leaves", async () => !(await full(film)));
  await until("the interface is back", () => ui.eval(`!document.querySelector(".window.full")`));

  // The window full screen first: the page lets go, and the window keeps it.
  await ui.eval(`craEngine.send(JSON.stringify({ do: "fullScreenWindow" }))`);
  await until("the window has the screen", () => ui.eval(`innerWidth === screen.width && innerHeight === screen.height`));
  await sleep(500);
  await real(`click ${await at(60, 60)}`);
  await until("the page takes it", async () => (await full(film)) && ui.eval(`!!document.querySelector(".window.full")`));
  await film.eval("document.exitFullscreen()");
  await until("the page lets go", async () => !(await full(film)));
  await until("the interface is back in the full window", () => ui.eval(`!document.querySelector(".window.full")`));
  picture("window-full");
  await ui.eval(`craEngine.send(JSON.stringify({ do: "fullScreenWindow" }))`);
  await until("the window leaves too", () => ui.eval(`innerHeight < screen.height`));
  await sleep(500);

  const keys = await open("/keys");
  await real(`click ${await at(60, 60)}`);
  await until("a page has the screen", () => full(keys));
  // Chromium may ask first whether it gets the keys.
  for (let i = 0; i < 10; i++) { await ui.eval(allow); await sleep(150); }
  await real("tap Escape");
  await until("the first Esc is the page's", () => says("Esc again to exit fullscreen"));
  if (!(await full(keys))) throw new Error("it left at the first");
  picture("again");
  await real("tap Escape");
  await until("the second leaves", async () => !(await full(keys)));

  // Its button is under the middle of the window's page, or in the Peek.
  const signs = async () => {
    const sign = await page("/sign");
    if (!(await sign.eval("!!opener"))) throw new Error("the sign-in lost the page that asked");
    await sleep(800);
    picture(`sign-${await current()}`);
    await sign.eval("b.click()").catch(() => {});
    await until("it closes itself", async () => !(await list()).some((t) => t.url === `${site}/sign`));
  };
  const asks = await open("/asks");
  await real(`click ${await at(60, 60)}`);
  await until("a sign-in window is a tab", async () => (await current()).includes("Sign"));
  await signs();
  await until("and answers the page", () => asks.eval(`said.textContent === "signed"`));
  await until("which is back", async () => (await current()).includes("Asks"));
  await asks.eval(`said.textContent = ""`);
  await real("tap Control_L+d");
  await until("the tab is pinned", () => ui.eval(`(() => { const tab = document.querySelector("[aria-current=page]"), line = document.querySelector("nav .line"); return !!tab && !!line && !!(tab.compareDocumentPosition(line) & Node.DOCUMENT_POSITION_FOLLOWING); })()`));
  await sleep(400);
  await real(`click ${await at(60, 60)}`);
  await until("a pinned tab's is in a Peek", () => ui.eval(`!!document.querySelector("[data-peek]")`));
  await signs();
  await until("and answers it too", () => asks.eval(`said.textContent === "signed"`));
  await until("the Peek is gone", () => ui.eval(`!document.querySelector("[data-peek]")`));

  await open("/mail");
  await real(`click ${await at(60, 60)}`);
  await until("a site asks to open email links", () => ui.eval(allow));
  await sleep(500);
  await real("tap Control_L+comma");
  await until("Settings", () => ui.eval(`!!document.querySelector("[role=dialog][aria-label='Settings']")`));
  const press = (what) => ui.eval(`(() => { const b = [...document.querySelectorAll("[role=dialog][aria-label='Settings'] button")].find((e) => ${what}); b?.click(); return !!b; })()`);
  await until("its tabs", () => press(`e.role === "tab" && e.textContent.trim().startsWith("Tabs")`));
  await until("the page of links", () => press(`e.closest("nav") && e.textContent.trim() === "Behavior"`));
  await until("Websites… is there", () => press(`e.textContent.trim() === "Websites…"`));
  await until("the site is listed", () => ui.eval(`!!document.querySelector("[aria-label^='Remove 127.0.0.1']")`));
  picture("links");
  await ui.eval(`document.querySelector("[aria-label^='Remove 127.0.0.1']").click()`);
  await until("and removed", () => ui.eval(`document.querySelector("[aria-label='Websites that open links']")?.textContent.includes("When a website like Gmail")`));
});
