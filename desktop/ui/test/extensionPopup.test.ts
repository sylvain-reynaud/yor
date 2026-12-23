// Where an extension's popup hangs: all of it in the window, whatever its width.
import { describe, expect, it } from "vitest";
import { popupButton } from "../src/extensionPopup";
import { theWindow } from "./window";

describe("an extension's popup", () => {
  it("hangs from its button where the widest one fits", () => {
    expect(popupButton([900, 13, 32, 26])).toEqual([[900, 13, 32, 26]]);
    expect(popupButton([768, 13, 32, 26])).toEqual([[768, 13, 32, 26]]);
  });
  it("opens at the window's corner where one would leave the window by the left", () => {
    expect(popupButton([767, 13, 32, 26])).toEqual([]);
    expect(popupButton()).toEqual([]);
  });
});

describe("the window", () => {
  const w = theWindow();
  it("gives the engine no button in a sidebar on the left", () => {
    w.retell((s) => s);
    expect(w.last("sites")).toEqual({ do: "sites", at: [] });
  });
});
