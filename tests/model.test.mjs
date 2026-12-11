import {readFileSync} from "node:fs";
import vm from "node:vm";
import {test} from "node:test";
import assert from "node:assert/strict";
const m = vm.createContext({});
vm.runInContext(readFileSync(new URL("../Model.js", import.meta.url), "utf8"), m);
const opt = value => ({value});
test("explicit web preference survives mpv discovery", () => assert.equal(m.player([opt("mpv.desktop")], "web"), "web"));
test("auto favors mpv then legacy, never picks an unrelated app", () => {
  assert.equal(m.player([opt("vlc.desktop"),opt("mpv.desktop")], ""), "mpv.desktop");
  assert.equal(m.player([opt("mpv-cli")], ""), "mpv-cli");
  assert.equal(m.player([opt("vlc.desktop")], ""), "web");
});
test("a removed player safely falls back and existing preference wins", () => {
  assert.equal(m.player([opt("mpv.desktop")], "removed"), "mpv.desktop");
  assert.equal(m.player([opt("vlc.desktop")], "vlc.desktop"), "vlc.desktop");
});
test("station and quality fallbacks only choose advertised items", () => {
  assert.equal(m.pick([opt("a"),opt("b")],"b","a").value,"b");
  assert.equal(m.pick([opt("a"),opt("b")],"removed","b").value,"b");
  assert.equal(m.pick([opt("a")],"aacp-low","mp3-highest").value,"a");
  assert.equal(m.pick([],"missing",""),null);
});
test("unknown display reverts to Compact", () => {
  assert.equal(m.look("sleeve"),"compact");
  assert.equal(m.look("tuner"),"tuner");
  assert.equal(m.look("removed"),"compact");
});

test("convert measured bitrate and sample rate into display units", () => {
  const s = m.streamReading(JSON.stringify({kind:"somafm-stream",bitsPerSecond:127940,
    codec:"mp3float",sampleRate:44100,channels:2,artist:"Juno",title:"  Waves\nApart  "}));
  assert.equal(s.bitrate,"128 kb/s");
  assert.equal(s.details,"128 kb/s · MP3 · 44.1 kHz · 2 ch");
  assert.equal(s.track,"Juno — Waves Apart");
});
test("each reading clears missing fields and rejects unrelated output", () => {
  for (const line of ["log line", "null", '{"kind":"another-script"}']) assert.equal(m.streamReading(line),null);
  const s = m.streamReading('{"kind":"somafm-stream","bitsPerSecond":-1,"codec":"aac","buffering":true}');
  assert.equal(s.details,"AAC");
  assert.equal(s.bitrate,"");
  assert.equal(s.track,"");
  assert.equal(s.buffering,true);
});

test("the complete broadcast title survives beyond the old display limit", () => {
  const title = "Variations 🎵 ".repeat(48) + "Finale";
  const s = m.streamReading(JSON.stringify({kind:"somafm-stream", title, artist:"Ensemble"}));
  assert.equal(s.track, "Ensemble — " + title);
});
