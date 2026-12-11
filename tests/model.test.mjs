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
  assert.equal(m.look("sleeve"),"sleeve");
  assert.equal(m.look("tuner"),"tuner");
  assert.equal(m.look("removed"),"compact");
});
