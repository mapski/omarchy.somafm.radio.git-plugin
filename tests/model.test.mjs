import {readFileSync} from "node:fs";
import vm from "node:vm";
import {test} from "node:test";
import assert from "node:assert/strict";
const m = vm.createContext({});
vm.runInContext(readFileSync(new URL("../Model.js", import.meta.url), "utf8"), m);
const opt = value => ({value});
test("Best sound prefers AAC, preserves 1.2.1 choices and never invents an edition", () => {
  const options=["aacp-low","mp3-highest","aac-highest","aacp-high"].map(opt);
  assert.equal(m.edition(options,{},"gsclassic").value,"aac-highest");
  assert.equal(m.edition(options,{quality:"mp3-highest"},"gsclassic").value,"mp3-highest");
  assert.equal(m.edition(options.slice(0,2),{},"gsclassic").value,"mp3-highest");
  assert.equal(m.edition(options.slice(3),{},"gsclassic").value,"aacp-high");
  assert.equal(m.edition([],{},"gsclassic"),null);
});
test("station overrides stay separate and disabling them restores the global choice", () => {
  const options=["aac-highest","mp3-highest","aacp-low"].map(opt);
  const p={quality:"aacp-low", stationQualities:{gsclassic:"mp3-highest"}};
  assert.equal(m.edition(options,p,"gsclassic").value,"mp3-highest");
  assert.equal(m.edition(options,p,"other").value,"aacp-low");
  p.perStation=false;
  assert.equal(m.edition(options,p,"gsclassic").value,"aacp-low");
  assert.equal(m.edition(options,{quality:"removed"},"abc").value,"aac-highest");
});
test("clamp controls and bound consecutive reconnects", () => {
  assert.equal(m.percent(180,50),100);
  assert.equal(m.percent(0,50),0);
  assert.equal(m.percent("no",50),50);
  assert.equal(m.waitSeconds(20),3);
  assert.equal(m.waitSeconds(6),6);
  assert.deepEqual([0,1,2,3].map(n=>m.retryDelay(n)),[2000,5000,10000,0]);
});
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
test("buffer and player volume allow zero and clear on missing data", () => {
  const reading = data => m.streamReading(JSON.stringify({kind:"somafm-stream",...data}));
  assert.equal(reading({cacheSeconds:0}).cache,0);
  assert.equal(reading({volume:0}).volume,0);
  assert.equal(reading({cacheSeconds:2.3}).cache,2.3);
  assert.equal(reading({cacheSeconds:-99}).cache,null);
  assert.equal(reading({}).volume,null);
});

test("the complete broadcast title survives beyond the old display limit", () => {
  const title = "Variations 🎵 ".repeat(48) + "Finale";
  const s = m.streamReading(JSON.stringify({kind:"somafm-stream", title, artist:"Ensemble"}));
  assert.equal(s.track, "Ensemble — " + title);
});
