/**
 * voice: push-to-talk dictation and a classic robot voice for replies. All audio work is done by
 * ~/.local/bin/ency-voice (whisper.cpp or Superwhisper for speech recognition, espeak-ng and sox for the voice),
 * so nothing here touches the GPU or blocks the TUI.
 *  - alt+v   start dictating; press again to finish. The stop trigger (/voice stop) also ends it: by default a
 *            sentence followed by a long pause, or a stop phrase. The words go into the prompt box. End with
 *            "send it" to send, say "scratch that" to take the last dictation back.
 *  - alt+s   stop speaking, cancel a recording and leave conversation mode
 *  - replies are spoken sentence by sentence while they stream (only the answer text: never thinking or tool output;
 *    code blocks and tables are described). A new prompt or Esc cuts the voice off.
 *  - /voice on|off|mute|status|test|selftest|preset NAME|speed WPM|brief on|off|autosend on|off|stop MODE|converse
 *  - /say TEXT
 *  - pi --voice (or pi-local --voice) speaks replies for this session. Settings persist in
 *    ~/.config/encyclopidia/voice.json; until /voice on or off is used, VOICE_DEFAULT=on in
 *    ~/.config/encyclopidia/env speaks replies in every session.
 * Installed as extensions/voice/index.ts only when voice is chosen in install.sh; speech-text.ts holds the text rules
 * (tests/speech_text.test.ts). The voice does not depend on the model: it follows Pi's message stream, so every
 * model in the /model picker is spoken the same way. ENCY_VOICE_BIN points at another engine (tests).
 */
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { spawn, spawnSync, type ChildProcess } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import { ConversationContext, SentenceChunker, messageText, spokenCommand } from "./speech-text.ts";

const INSTALLED = join(homedir(), ".local/bin/ency-voice");
const BIN = process.env.ENCY_VOICE_BIN || (existsSync(INSTALLED) ? INSTALLED : "ency-voice");
const SETTINGS = join(homedir(), ".config/encyclopidia/voice.json");
// what is on screen, for the dictation prompt: ency-voice primes whisper with the terms of this conversation
const CONTEXT = join(process.env.XDG_STATE_HOME || join(homedir(), ".local/state"), "ency-voice", "context.txt");
const SUBCOMMANDS = ["on", "off", "mute", "status", "test", "selftest", "preset", "speed", "brief", "autosend", "stop", "converse"];
const STOP_MODES: Record<string, string> = {
  pause: "a sentence followed by a long pause, or a stop phrase",
  phrase: "a stop phrase: \"send it\" or \"stop listening\"",
  key: "only alt+v",
};
const TOOL_PHRASE: Record<string, string> = {
  lookup: "Checking the library.", lookup_open: "Reading a source.", bash: "Running a command.", read: "Reading a file.",
  write: "Writing a file.", edit: "Editing a file.", grep: "Searching.", find: "Searching.", vote: "Double-checking.",
};
const TOOL_PHRASE_AFTER_MS = 4000;     // say what a tool is doing only when it takes this long
const CONVERSE_WAIT_S = 20;            // conversation mode gives up when nothing is said for this long

type Settings = { speak: boolean; preset: string; speed?: number; brief: boolean; autosend: boolean; stop: string };
type Out = { code: number; out: string; err: string };

function loadSettings(): Settings {
  // VOICE_DEFAULT (from the installer) applies until /voice on or off saves a choice
  const base: Settings = { speak: process.env.VOICE_DEFAULT === "on", preset: process.env.VOICE_PRESET || "robot", brief: false, autosend: false,
    stop: process.env.VOICE_STOP && process.env.VOICE_STOP in STOP_MODES ? process.env.VOICE_STOP : "pause" };
  try { return { ...base, ...JSON.parse(readFileSync(SETTINGS, "utf8")) }; } catch { return base; }
}

function saveSettings(s: Settings): void {
  try { mkdirSync(dirname(SETTINGS), { recursive: true }); writeFileSync(SETTINGS, JSON.stringify(s, null, 2) + "\n"); }
  catch { /* read-only home: settings last for this session */ }
}

/** run ency-voice; the child is handed to onChild so it can be killed */
function voice(args: string[], env: Record<string, string> = {}, onChild?: (c: ChildProcess) => void): Promise<Out> {
  return new Promise((resolve) => {
    let p: ChildProcess;
    try { p = spawn(BIN, args, { stdio: ["ignore", "pipe", "pipe"], env: { ...process.env, ...env } }); }
    catch (e) { resolve({ code: 127, out: "", err: String(e) }); return; }
    let out = "", err = "";
    p.stdout?.on("data", (d) => (out += d));
    p.stderr?.on("data", (d) => (err += d));
    p.on("error", (e) => resolve({ code: 127, out, err: err + String(e) }));
    p.on("close", (code, sig) => resolve({ code: code ?? (sig === "SIGINT" ? 130 : 1), out: out.trim(), err: err.trim() }));
    onChild?.(p);
  });
}

export default function (pi: ExtensionAPI) {
  let settings = loadSettings();
  let sessionSpeak = false;          // --voice: this session only
  let muted = false;                 // /voice mute: silence for this session only
  let ui: ExtensionContext["ui"] | undefined;
  let idle = () => true;

  // ---------- speaking ----------
  const queue: string[] = [];
  let speaking: ChildProcess | null = null;
  let gen = 0;                       // bumped by stopSpeech so in-flight sentences are dropped
  let drained: (() => void)[] = [];
  const freshChunker = () => new SentenceChunker({ brief: settings.brief });
  let chunker = freshChunker();
  let presetNames: string[] | null = null;
  let warnedSilent = false;          // say "the voice is missing" once per session, not once per sentence

  // Stopping the voice does not stop the model: hush what is still streaming in.
  let hushMessage = false;           // a new prompt was typed: the rest of the reply being streamed stays silent
  let hushRun = false;               // alt+s: the rest of this run stays silent
  const speakOn = () => (settings.speak || sessionSpeak) && !muted;
  const voiceActive = () => (speakOn() || converse) && !hushMessage && !hushRun;
  const sayEnv = (): Record<string, string> => (settings.speed ? { VOICE_SPEED: String(settings.speed) } : {});

  let pumping = false;               // one worker speaks the queue; stopSpeech retires it by bumping gen

  function enqueue(sentences: string[]): void {
    if (!sentences.length) return;
    queue.push(...sentences);
    if (!pumping) void pump();
  }

  async function pump(): Promise<void> {
    pumping = true;
    const my = gen;
    while (queue.length && my === gen) {
      const s = queue.shift()!;
      let mine: ChildProcess | null = null;
      const r = await voice(["say", "--preset", settings.preset, "--", s], sayEnv(), (c) => { mine = c; speaking = c; setStatus(); });
      if (speaking === mine) speaking = null;
      if (my === gen && (r.code === 3 || r.code === 5 || r.code === 127)) {   // no espeak-ng, no audio device, no engine
        if (!warnedSilent) notify(r.err || "ency-voice is not installed (run install.sh with voice on)", "warning");
        warnedSilent = true; queue.length = 0;
      }
    }
    if (my !== gen) return;          // stopped: a newer worker (if any) owns the queue now
    pumping = false; setStatus();
    releaseDrained();
  }

  function releaseDrained(): void { const d = drained; drained = []; d.forEach((f) => f()); }
  const untilQuiet = () => (pumping ? new Promise<void>((r) => drained.push(r)) : Promise.resolve());

  function stopSpeech(): void {
    const active = pumping || speaking !== null || rec !== null;
    gen++; pumping = false; queue.length = 0; chunker = freshChunker();
    if (active) spawnSync(BIN, ["stop"], { stdio: "ignore", timeout: 3000 });   // first: it stops the whole player tree
    if (speaking) { try { speaking.kill(); } catch { /* gone */ } speaking = null; }
    releaseDrained();
    setStatus();
  }

  // ---------- dictation ----------
  let rec: { child: ChildProcess | null; started: number; timer?: ReturnType<typeof setInterval> } | null = null;
  let transcribing = false;
  let beforeDictation = "";          // editor text before the last dictation, for "scratch that"
  let converse = false;
  const conversation = new ConversationContext();

  /** write the conversation and the prompt box for ency-voice; an empty file when there is nothing yet */
  function writeContext(): Record<string, string> {
    try { mkdirSync(dirname(CONTEXT), { recursive: true }); writeFileSync(CONTEXT, conversation.with(ui?.getEditorText() ?? "")); }
    catch { return {}; }
    return { VOICE_CONTEXT: CONTEXT };
  }

  async function startListening(wait?: number): Promise<void> {
    if (rec || transcribing) return;
    stopSpeech();                    // never record the assistant's own voice
    rec = { child: null, started: Date.now() };
    rec.timer = setInterval(() => setStatus(), 200);
    setStatus();
    const args = ["listen", "--stop", settings.stop, ...(wait ? ["--wait", String(wait)] : [])];
    const r = await voice(args, writeContext(), (c) => rec && (rec.child = c));
    if (rec?.timer) clearInterval(rec.timer);
    rec = null; transcribing = false; setStatus();
    if (r.code === 130) { if (converse) endConverse("conversation mode off"); return; }
    if (r.code !== 0) { notify(r.err || `dictation failed (exit ${r.code})`, "warning"); if (converse) endConverse(); return; }
    handleTranscript(r.out);
  }

  function finishListening(): void {
    if (!rec) return;
    transcribing = true; setStatus();
    spawnSync(BIN, ["finish"], { stdio: "ignore", timeout: 3000 });
  }

  function handleTranscript(raw: string): void {
    if (!raw) {
      if (converse) endConverse("no speech heard; conversation mode off");
      else notify("no speech heard", "info");
      return;
    }
    const { text, action } = spokenCommand(raw);
    const current = ui?.getEditorText() ?? "";
    if (action === "clear") { ui?.setEditorText(beforeDictation); return; }
    beforeDictation = current;
    const combined = [current.trim(), text].filter(Boolean).join(" ");
    // "... stop listening": what came before it is kept in the prompt box, not sent
    if (action === "stop") { if (text) ui?.setEditorText(combined); endConverse("conversation mode off"); return; }
    if (action === "send" || settings.autosend || converse) {
      if (!combined) return;
      ui?.setEditorText("");
      if (idle()) pi.sendUserMessage(combined); else pi.sendUserMessage(combined, { deliverAs: "followUp" });
    } else {
      ui?.setEditorText(combined);
    }
  }

  // ---------- conversation mode ----------
  function setConverseWidget(state: string | undefined): void {
    try { ui?.setWidget("voice", state ? [`voice conversation: ${state}   (alt+s or "stop listening" to end)`] : undefined); }
    catch { /* no UI */ }
  }

  function endConverse(msg?: string): void {
    if (!converse) return;
    converse = false; setConverseWidget(undefined);
    if (msg) notify(msg, "info");
  }

  async function converseListen(): Promise<void> {
    if (!converse) return;
    await untilQuiet();
    if (!converse) return;
    setConverseWidget("🎙 listening");
    await startListening(CONVERSE_WAIT_S);
    if (converse) setConverseWidget("🧠 thinking");
  }

  // ---------- UI helpers ----------
  function notify(msg: string, kind: "info" | "warning" | "error" = "info"): void {
    try { ui?.notify(msg, kind); } catch { /* no UI */ }
  }

  function setStatus(): void {
    let s: string | undefined;
    if (rec && !transcribing) s = `● REC ${((Date.now() - rec.started) / 1000).toFixed(1)}s`;
    else if (rec || transcribing) s = "… transcribing";
    else if (speaking) s = `🔊 ${settings.preset}`;
    else if (speakOn()) s = `voice: ${settings.preset}`;
    try { ui?.setStatus("voice", s); } catch { /* no UI */ }
  }

  function presets(): string[] {
    if (presetNames) return presetNames;
    const r = spawnSync(BIN, ["presets"], { encoding: "utf8", timeout: 3000 });
    presetNames = (r.stdout || "").split("\n").map((l) => l.split("\t")[0]).filter(Boolean);
    return presetNames;
  }

  const remember = (ctx: ExtensionContext) => { ui = ctx.ui; idle = () => ctx.isIdle(); };

  // ---------- events ----------
  pi.registerFlag("voice", { description: "Speak replies aloud (robot voice)", type: "boolean", default: false });

  pi.on("session_start", async (_e, ctx) => {
    remember(ctx);
    sessionSpeak = pi.getFlag("voice") === true;
    setStatus();
  });

  pi.on("input", async (event, ctx) => {
    remember(ctx);
    conversation.add(event.text);
    if (event.source !== "interactive") return;
    stopSpeech();                                                   // a new prompt cuts the voice off,
    hushMessage = !idle();                                          // and the reply still streaming stays silent
    hushRun = false;
  });

  pi.on("agent_start", async () => { hushRun = false; });

  pi.on("message_start", async (event) => {
    if (event.message.role !== "assistant") return;
    hushMessage = false;
    chunker = freshChunker();
  });

  pi.on("message_update", async (event) => {
    if (!voiceActive()) return;
    const e = event.assistantMessageEvent;
    if (e.type === "text_delta") enqueue(chunker.push(e.delta));      // thinking_delta is never spoken
  });

  pi.on("message_end", async (event) => {
    if (event.message.role !== "assistant") return;
    conversation.add(messageText(event.message.content));
    if (!voiceActive()) return;
    enqueue(chunker.flush());
  });

  const toolTimers = new Map<string, ReturnType<typeof setTimeout>>();
  pi.on("tool_execution_start", async (event) => {
    if (!voiceActive()) return;
    const phrase = TOOL_PHRASE[event.toolName];
    if (phrase) toolTimers.set(event.toolCallId, setTimeout(() => enqueue([phrase]), TOOL_PHRASE_AFTER_MS));
  });
  pi.on("tool_execution_end", async (event) => {
    const t = toolTimers.get(event.toolCallId);
    if (t) { clearTimeout(t); toolTimers.delete(event.toolCallId); }
  });

  pi.on("agent_settled", async (event, ctx) => {
    remember(ctx);
    for (const t of toolTimers.values()) clearTimeout(t);
    toolTimers.clear();
    if (event.aborted) { stopSpeech(); endConverse("conversation mode off"); return; }
    if (converse) void converseListen();
  });

  pi.on("session_shutdown", async () => {
    converse = false;
    stopSpeech();
    if (rec?.child) { try { rec.child.kill(); } catch { /* gone */ } }
  });

  // ---------- keys ----------
  pi.registerShortcut("alt+v", {
    description: "Dictate: start, or finish and transcribe",
    handler: async (ctx) => { remember(ctx); if (rec) finishListening(); else void startListening(); },
  });

  pi.registerShortcut("alt+s", {
    description: "Stop speaking, cancel dictation, end conversation mode",
    handler: async (ctx) => {
      remember(ctx);
      endConverse("conversation mode off");                         // first, so the listen loop does not resume
      stopSpeech();
      hushRun = !idle();                                            // the model may still be writing
    },
  });

  // ---------- commands ----------
  pi.registerCommand("voice", {
    description: "Voice: on|off|mute|status|test|selftest|preset NAME|speed WPM|brief on|off|autosend on|off|stop pause|phrase|key|converse",
    getArgumentCompletions: (prefix) => {
      const [sub, arg = ""] = prefix.split(/\s+/, 2);
      if (prefix.includes(" ")) {
        if (sub === "preset") return presets().filter((p) => p.startsWith(arg)).map((p) => ({ value: `preset ${p}`, label: p }));
        if (sub === "stop") return Object.keys(STOP_MODES).filter((m) => m.startsWith(arg)).map((m) => ({ value: `stop ${m}`, label: m, description: STOP_MODES[m] }));
        if (sub === "brief" || sub === "autosend") return ["on", "off"].map((v) => ({ value: `${sub} ${v}`, label: v }));
        return null;
      }
      return SUBCOMMANDS.filter((s) => s.startsWith(sub)).map((s) => ({ value: s, label: s }));
    },
    handler: async (args, ctx) => {
      remember(ctx);
      const [sub = "status", arg = ""] = args.trim().split(/\s+/, 2);
      const onOff = (v: string) => v === "on" || v === "yes" || v === "true";
      switch (sub) {
        case "on": settings.speak = true; muted = false; saveSettings(settings); notify(`replies will be spoken (${settings.preset})`); break;
        case "off": settings.speak = false; sessionSpeak = false; saveSettings(settings); stopSpeech(); notify("replies will not be spoken"); break;
        case "mute": muted = !muted; if (muted) stopSpeech(); notify(muted ? "voice muted for this session" : "voice unmuted"); break;
        case "preset":
          if (!presets().includes(arg)) { notify(`presets: ${presets().join(", ")}`, arg ? "warning" : "info"); break; }
          settings.preset = arg; saveSettings(settings); enqueue([`Voice set to ${arg}.`]); break;
        case "speed": {
          const n = Number(arg);
          if (!arg) { settings.speed = undefined; notify("speed: preset default"); }
          else if (!Number.isFinite(n) || n < 80 || n > 450) { notify("speed is words per minute, 80 to 450", "warning"); break; }
          else { settings.speed = n; notify(`speed: ${n} words per minute`); }
          saveSettings(settings); break;
        }
        case "brief": settings.brief = onOff(arg); saveSettings(settings); notify(`brief replies ${settings.brief ? "on" : "off"}`); break;
        case "autosend": settings.autosend = onOff(arg); saveSettings(settings); notify(`dictation ${settings.autosend ? "sends straight away" : "goes into the prompt box"}`); break;
        case "stop":
          if (!(arg in STOP_MODES)) {
            notify(`dictation stops on ${settings.stop}: ${STOP_MODES[settings.stop]}\n` +
              Object.entries(STOP_MODES).map(([m, d]) => `  /voice stop ${m}: ${d}`).join("\n"), arg ? "warning" : "info");
            break;
          }
          settings.stop = arg; saveSettings(settings); notify(`dictation stops on ${arg}: ${STOP_MODES[arg]}`); break;
        case "test": enqueue([`Voice check. This is the ${settings.preset} voice.`]); break;
        case "selftest": {
          notify("voice selftest running ...");
          const r = await voice(["selftest"]);
          notify((r.out + (r.err ? `\n${r.err}` : "")).trim() || `exit ${r.code}`, r.code === 0 ? "info" : "warning");
          break;
        }
        case "converse":
          if (converse) { endConverse("conversation mode off"); break; }
          converse = true; notify("conversation mode: speak after the beep; alt+s or \"stop listening\" to end");
          void converseListen(); break;
        case "status": default: {
          const r = await voice(["status"]);
          notify(`${r.out || r.err}\nspeak replies=${speakOn() ? "yes" : "no"} brief=${settings.brief} autosend=${settings.autosend} stop=${settings.stop}` +
            `${settings.speed ? ` speed=${settings.speed}` : ""}${muted ? " (muted)" : ""}`, r.code === 0 ? "info" : "warning");
        }
      }
      setStatus();
    },
  });

  pi.registerCommand("say", {
    description: "Say TEXT in the current voice",
    handler: async (args, ctx) => { remember(ctx); if (args.trim()) enqueue(new SentenceChunker().push(args.trim() + "\n")); },
  });
}
