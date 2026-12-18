// Design exercise in rendered pixels. Supply text measurements for the returned
// text width and chosen font. This does not emulate Roblox's layout engine.
const gap = 10;
const padding = 16;
const bodyPadding = 10;
const target = 44;

function positive(value, name) {
  if (!Number.isFinite(value) || value <= 0) throw new RangeError(`Invalid ${name}`);
  return value;
}

function measureWidth({ safeWidth, maxWidth = 560, margin = 12 }) {
  positive(safeWidth, "safe width");
  positive(maxWidth, "maximum width");
  if (!Number.isFinite(margin) || margin < 0) throw new RangeError("Invalid margin");
  const panelWidth = Math.min(maxWidth, safeWidth - margin * 2);
  const textWidth = panelWidth - padding * 2 - bodyPadding * 2;
  if (textWidth <= 0) throw new RangeError("Insufficient width for text");
  return { panelWidth, textWidth };
}

function layout({ safeWidth, safeHeight, textHeight, headerHeight = 68,
  buttonWidths = [88, 110, 88], maxWidth = 560, margin = 12 }) {
  const { panelWidth, textWidth } = measureWidth({ safeWidth, maxWidth, margin });
  positive(safeHeight, "safe height");
  positive(textHeight, "text height");
  positive(headerHeight, "header height");
  if (!Array.isArray(buttonWidths) || buttonWidths.length !== 3) throw new RangeError("Three button widths required");
  const widths = buttonWidths.map(w => Math.max(target, positive(w, "button width")));
  const innerWidth = panelWidth - padding * 2;
  if (innerWidth < Math.max(...widths)) throw new RangeError("Insufficient width for controls");
  const stacked = widths.reduce((a, b) => a + b, 0) + gap * 2 > innerWidth;
  const footerHeight = stacked ? target * 3 + gap * 2 : target;
  const chrome = padding * 2 + headerHeight + gap * 2 + footerHeight;
  const bodyHeight = textHeight + bodyPadding * 2;
  const available = safeHeight - margin * 2;
  // When the fixed chrome leaves no useful reading area, let the whole panel
  // scroll. Otherwise keep actions visible and scroll the reading area only.
  const pageScroll = available - chrome < target;
  const shownBody = pageScroll ? bodyHeight : Math.min(bodyHeight, available - chrome);
  const contentHeight = chrome + shownBody;
  const panelHeight = pageScroll ? available : contentHeight;
  if (panelHeight <= 0) throw new RangeError("Insufficient height for panel");
  return { panelWidth, textWidth, panelHeight, contentHeight, bodyHeight, shownBody,
    footerHeight, stacked, scroll: pageScroll ? "panel" : shownBody < bodyHeight ? "body" : "none",
    x: (safeWidth - panelWidth) / 2, y: (safeHeight - panelHeight) / 2 };
}

if (require.main === module) {
  // Heights are illustrative inputs. Measure with the target font and width.
  for (const [safeWidth, safeHeight, textHeight] of [[1524, 764, 60], [750, 381, 80], [320, 240, 120]]) {
    const result = layout({ safeWidth, safeHeight, textHeight });
    console.log(`${safeWidth} × ${safeHeight}`, result);
  }
}
module.exports = { measureWidth, layout };
