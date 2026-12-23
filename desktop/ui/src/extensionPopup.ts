/** The widest an extension's popup gets: Chromium's ExtensionPopup::kMaxSize. */
export const widest = 800;

/** The button an extension's popup hangs from, its right edge on the button's: `button` (x, y, width, height), or none when the
 *  widest popup would leave the window by the left. Without one it opens at the window's corner (CraCore's ExtensionPopupCorner). */
export const popupButton = (button?: number[]): number[][] => (button && button[0]! + button[2]! >= widest ? [button] : []);
