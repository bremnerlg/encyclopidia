// Integration tests for pi-agent/extensions/voice/index.ts: the real extension, a fake Pi (events, shortcuts,
// commands, editor) and a stub ency-voice that logs what it is asked to do. Run: node --test tests/voice_extension.test.ts
import { after, before, test } from "node:test";
import assert from "node:assert/strict";
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const home = mkdtempSync(join(tmpdir(), "voice-ext-"));
const log = join(home, "calls.log");
const heard = join(home, "heard.txt");

type Handler = (event: any, ctx: any) => any;
const handlers = new Map<string, Handler[]>();
const shortcuts = new Map<string, (ctx: any) => any>();
const commands = new Map<string, { handler: (args: string, ctx: any) => any; getArgumentCompletions?: (p: string) => any }>();
const sent: { text: string; opts?: unknown }[] = [];
let editor = "";
const notes: string[] = [];
const ctx = {
  ui: {
    notify: (m: string) => notes.push(m), setStatus: () => {}, setWidget: () => {},
    getEditorText: () => editor, setEditorText: (t: string) => { editor = t; },
  },
  isIdle: () => idleNow,
};
let idleNow = true;
const pi = {
  on: (e: string, h: Handler) => handlers.set(e, [...(handlers.get(e) ?? []), h]),
  registerShortcut: (k: string, o: { handler: (ctx: any) => any }) => shortcuts.set(k, o.handler),
  registerCommand: (n: string, o: any) => commands.set(n, o),
  registerFlag: () => {}, getFlag: () => false,
  sendUserMessage: (text: string, opts?: unknown) => sent.push({ text, opts }),
};
const emit = async (e: string, event: any = {}) => { for (const h of handlers.get(e) ?? []) await h({ type: e, ...event }, ctx); };
const calls = () => (existsSync(log) ? readFileSync(log, "utf8").trim().split("\n").filter(Boolean) : []);
const said = () => calls().filter((c) => c.startsWith("say ")).map((c) => c.replace(/^say --preset \S+ -- /, ""));
const until = async (ok: () => boolean, ms = 3000) => {
  for (const t0 = Date.now(); !ok(); ) { if (Date.now() - t0 > ms) throw new Error("timed out"); await new Promise((r) => setTimeout(r, 20)); }
};
const reply = async (...deltas: { type: string; delta: string }[]) => {
  await emit("message_start", { message: { role: "assistant" } });
  for (const d of deltas) await emit("message_update", { message: { role: "assistant" }, assistantMessageEvent: d });
  await emit("message_end", { message: { role: "assistant" } });
};
const text = (delta: string) => ({ type: "text_delta", delta });

before(async () => {
  mkdirSync(join(home, ".local/bin"), { recursive: true });
  const bin = join(home, ".local/bin/ency-voice");
  writeFileSync(bin, `#!/usr/bin/env bash
echo "$*" >>"${log}"
case "$1" in
  listen) [ -n "\${VOICE_CONTEXT:-}" ] && cp "\$VOICE_CONTEXT" "${home}/context.seen"; cat "${heard}" ;;
  presets) printf 'robot\\tclassic\\ndalek\\tharsh\\n' ;;
  say) [ ! -e "${home}/slow" ] || sleep 5 ;;
  status) printf 'stt=whisper\nmodel=/m/ggml-base.en-q8_0.bin\nespeak=yes\n' ;;
esac
`);
  chmodSync(bin, 0o755);
  process.env.HOME = home;
  delete process.env.XDG_STATE_HOME;                 // the context file goes under the test home
  const mod = await import("../pi-agent/extensions/voice/index.ts");
  (mod.default as unknown as (api: typeof pi) => void)(pi);
  await emit("session_start");
});

after(() => rmSync(home, { recursive: true, force: true }));

test("nothing is spoken while voice is off", async () => {
  await reply(text("Hello there. "));
  await new Promise((r) => setTimeout(r, 100));
  assert.deepEqual(said(), []);
});

test("/voice on speaks the answer in order, describes code, skips thinking, and is saved", async () => {
  await commands.get("voice")!.handler("on", ctx);
  await reply({ type: "thinking_delta", delta: "secret plan. " }, text("Hello the"), text("re. Code:\n```c\nx;\n``"), text("`\nDone."));
  await until(() => said().length >= 4);
  assert.deepEqual(said(), ["Hello there.", "Code:", "Code block, 1 line of C.", "Done."]);
  assert.equal(JSON.parse(readFileSync(join(home, ".config/encyclopidia/voice.json"), "utf8")).speak, true);
});

test("dictation goes into the prompt box, and 'scratch that' takes it back", async () => {
  editor = "hi";
  writeFileSync(heard, "turn on the LED\n");
  await shortcuts.get("alt+v")!(ctx);
  await until(() => editor !== "hi");
  assert.equal(editor, "hi turn on the LED");
  writeFileSync(heard, "Scratch that.\n");
  await shortcuts.get("alt+v")!(ctx);
  await until(() => editor === "hi");
  assert.ok(calls().some((c) => c === "listen --stop pause"));
});

test("'send it' sends the prompt box plus the dictation", async () => {
  editor = "about resistors:";
  writeFileSync(heard, "what is Ohm's law, send it.\n");
  await shortcuts.get("alt+v")!(ctx);
  await until(() => sent.length > 0);
  assert.deepEqual(sent[0], { text: "about resistors: what is Ohm's law", opts: undefined });
  assert.equal(editor, "");
});

test("a typed prompt, alt+s and Esc stop the voice; with nothing playing nothing is stopped", async () => {
  const stops = () => calls().filter((c) => c === "stop").length;
  const speak = async () => { const k = said().length; await commands.get("say")!.handler("Hold on.", ctx); await until(() => said().length > k); };
  writeFileSync(join(home, "slow"), "");                           // each sentence plays until stopped
  let n = stops(); await speak(); await emit("input", { source: "interactive", text: "next question" });
  assert.equal(stops(), n + 1);
  n = stops(); await speak(); await shortcuts.get("alt+s")!(ctx); assert.equal(stops(), n + 1);
  n = stops(); await speak(); await emit("agent_settled", { aborted: true }); assert.equal(stops(), n + 1);
  rmSync(join(home, "slow"));
  n = stops(); await emit("input", { source: "interactive", text: "while quiet" }); assert.equal(stops(), n);
  n = stops(); await emit("input", { source: "extension", text: "from dictation" }); assert.equal(stops(), n);
});

test("presets complete with descriptions, and an unknown preset is refused", async () => {
  const v = commands.get("voice")!;
  assert.deepEqual(v.getArgumentCompletions!("preset da"), [{ value: "preset dalek", label: "dalek", description: "harsh" }]);
  assert.deepEqual(v.getArgumentCompletions!("pr").map((c: any) => c.value), ["preset"]);
  assert.ok(v.getArgumentCompletions!("").every((c: any) => c.description));   // every subcommand says what it does
  await v.handler("preset bogus", ctx);
  assert.match(notes.at(-1)!, /voices: robot \(current\), dalek/);
  await v.handler("preset dalek", ctx);
  await until(() => calls().some((c) => c.startsWith("say --preset dalek -- Voice set to dalek.")));
});

test("/say speaks even when replies are off; brief mode counts the rest", async () => {
  const v = commands.get("voice")!;
  await v.handler("off", ctx);
  await commands.get("say")!.handler("Beep boop.", ctx);
  await until(() => said().includes("Beep boop."));
  await v.handler("on", ctx);
  await v.handler("brief on", ctx);
  await reply(text("First part.\n\nSecond part.\n\nThird part.\n"));
  await until(() => said().some((s) => s.startsWith("Plus 2 more parts")));
  assert.ok(!said().includes("Second part."));
  await v.handler("brief off", ctx);
});

test("alt+s while the model is still writing silences the rest of that run", async () => {
  await commands.get("voice")!.handler("on", ctx);
  idleNow = false;
  await emit("agent_start");
  await emit("message_start", { message: { role: "assistant" } });
  await emit("message_update", { assistantMessageEvent: text("Spoken first. ") });
  await until(() => said().includes("Spoken first."));
  await shortcuts.get("alt+s")!(ctx);
  await emit("message_update", { assistantMessageEvent: text("Not this. ") });
  await emit("message_end", { message: { role: "assistant" } });
  await reply(text("Nor the next message of the same run.\n"));
  idleNow = true;
  await emit("agent_start");                                        // the next prompt speaks again
  await reply(text("Back again.\n"));
  await until(() => said().includes("Back again."));
  assert.ok(!said().includes("Not this.") && !said().includes("Nor the next message of the same run."));
});

test("typing a prompt mid-reply silences the rest of that reply, not the next one", async () => {
  idleNow = false;
  await emit("message_start", { message: { role: "assistant" } });
  await emit("message_update", { assistantMessageEvent: text("Diodes conduct one way, rect") });
  await emit("input", { source: "interactive", text: "thanks, enough" });
  await emit("message_update", { assistantMessageEvent: text("ification and protection. ") });
  await emit("message_end", { message: { role: "assistant" } });
  await reply(text("You are welcome.\n"));
  idleNow = true;
  await until(() => said().includes("You are welcome."));
  assert.ok(!said().some((x) => x.includes("ification")));
});

test("conversation mode listens, sends, and ends on 'stop listening'", async () => {
  const n = sent.length;
  writeFileSync(heard, "what time is it\n");
  await commands.get("voice")!.handler("converse", ctx);
  await until(() => sent.length > n);
  assert.equal(sent.at(-1)!.text, "what time is it");
  writeFileSync(heard, "stop listening\n");
  await emit("agent_settled", { aborted: false });
  await until(() => notes.at(-1) === "conversation mode off");
  assert.ok(calls().some((c) => c === "listen --stop pause --wait 20"));
});

test("what ends dictation (/voice until) is a saved setting passed to the engine", async () => {
  await commands.get("voice")!.handler("until phrase", ctx);
  assert.equal(JSON.parse(readFileSync(join(home, ".config/encyclopidia/voice.json"), "utf8")).stop, "phrase");
  editor = "";
  writeFileSync(heard, "check the wiring, stop listening.\n");
  await shortcuts.get("alt+v")!(ctx);
  await until(() => editor !== "");
  assert.equal(editor, "check the wiring");                       // kept, not sent
  assert.ok(calls().some((c) => c === "listen --stop phrase"));
  await commands.get("voice")!.handler("until sometimes", ctx);
  assert.match(notes.at(-1)!, /dictation ends at a stop phrase/);
  await commands.get("voice")!.handler("until pause", ctx);
});

test("/voice alone explains what is on; toggles, speed and mute say what they did", async () => {
  const v = commands.get("voice")!;
  await v.handler("", ctx);
  assert.match(notes.at(-1)!, /^Replies: /);
  assert.match(notes.at(-1)!, /Dictation: alt\+v, which ends at a pause/);
  assert.match(notes.at(-1)!, /Speech recognition: whisper \(ggml-base\.en-q8_0\.bin\)/);
  const brief = () => JSON.parse(readFileSync(join(home, ".config/encyclopidia/voice.json"), "utf8")).brief;
  await v.handler("brief", ctx); assert.equal(brief(), true);      // no argument: toggle
  await v.handler("brief", ctx); assert.equal(brief(), false);
  await v.handler("speed 200", ctx); await v.handler("speed", ctx);
  assert.match(notes.at(-1)!, /speed: 200 words a minute/);         // no argument: show, not reset
  await v.handler("speed default", ctx); assert.match(notes.at(-1)!, /preset's own/);
  await v.handler("on", ctx); await v.handler("mute", ctx); await v.handler("", ctx);
  assert.match(notes.at(-1)!, /muted for this session/);
  await v.handler("unmute", ctx); assert.equal(notes.at(-1), "voice unmuted");
  await v.handler("bogus", ctx); assert.match(notes.at(-1)!, /unknown: \/voice bogus/);
});

test("/voice stop stops the voice like alt+s", async () => {
  writeFileSync(join(home, "slow"), "");
  const k = said().length; await commands.get("say")!.handler("Hold on.", ctx); await until(() => said().length > k);
  const n = calls().filter((c) => c === "stop").length;
  await commands.get("voice")!.handler("stop", ctx);
  assert.equal(calls().filter((c) => c === "stop").length, n + 1);
  rmSync(join(home, "slow"));
});

test("dictation is primed with the conversation on screen, without thinking or tool calls", async () => {
  await emit("input", { text: "How does the Michaelis-Menten model work?", source: "interactive" });
  await emit("message_end", { message: { role: "assistant", content: [
    { type: "thinking", thinking: "private chain of thought" },
    { type: "text", text: "It relates the reaction rate to the substrate concentration." },
    { type: "toolCall", name: "lookup", arguments: {} },
  ] } });
  editor = "and what is Km";
  writeFileSync(heard, "for the enzyme\n");
  await shortcuts.get("alt+v")!(ctx);
  await until(() => editor.endsWith("for the enzyme"));
  const seen = readFileSync(join(home, "context.seen"), "utf8");
  assert.match(seen, /Michaelis-Menten model/);
  assert.match(seen, /substrate concentration/);
  assert.match(seen, /and what is Km$/);
  assert.doesNotMatch(seen, /private chain|lookup/);
  assert.ok(existsSync(join(home, ".local/state/ency-voice/context.txt")));
});
