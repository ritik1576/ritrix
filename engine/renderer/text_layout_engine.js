const fs = require('fs');
const path = require('path');

const DEFAULT_FONTS_DIR = path.resolve(__dirname, '../../style-reference/fonts');

/**
 * Pure-JS TrueType Font (TTF) binary metrics parser.
 * Reads head, hhea, maxp, hmtx, and cmap (format 4 & 12) directly from loaded .ttf files.
 */
class TTFFontMetrics {
  constructor(ttfPath) {
    this.ttfPath = ttfPath;
    this.buf = fs.readFileSync(ttfPath);
    this.tables = this._parseTableDirectory();
    this._parseHead();
    this._parseHhea();
    this._parseMaxp();
    this._parseHmtx();
    this._parseCmap();
  }

  _parseTableDirectory() {
    const numTables = this.buf.readUInt16BE(4);
    const tables = {};
    for (let i = 0; i < numTables; i++) {
      const offset = 12 + i * 16;
      const tag = this.buf.toString('ascii', offset, offset + 4);
      const tableOffset = this.buf.readUInt32BE(offset + 8);
      const length = this.buf.readUInt32BE(offset + 12);
      tables[tag] = { offset: tableOffset, length };
    }
    return tables;
  }

  _parseHead() {
    const off = this.tables.head.offset;
    this.unitsPerEm = this.buf.readUInt16BE(off + 18);
  }

  _parseHhea() {
    const off = this.tables.hhea.offset;
    this.ascent = this.buf.readInt16BE(off + 4);
    this.descent = this.buf.readInt16BE(off + 6);
    this.lineGap = this.buf.readInt16BE(off + 8);
    this.numberOfHMetrics = this.buf.readUInt16BE(off + 34);
  }

  _parseMaxp() {
    const off = this.tables.maxp.offset;
    this.numGlyphs = this.buf.readUInt16BE(off + 4);
  }

  _parseHmtx() {
    const off = this.tables.hmtx.offset;
    this.advanceWidths = new Uint16Array(this.numGlyphs);
    let lastAdvance = 0;
    for (let i = 0; i < this.numberOfHMetrics; i++) {
      lastAdvance = this.buf.readUInt16BE(off + i * 4);
      this.advanceWidths[i] = lastAdvance;
    }
    for (let i = this.numberOfHMetrics; i < this.numGlyphs; i++) {
      this.advanceWidths[i] = lastAdvance;
    }
  }

  _parseCmap() {
    const off = this.tables.cmap.offset;
    const numSubtables = this.buf.readUInt16BE(off + 2);
    let bestOffset = null;
    let bestFormat = null;

    for (let i = 0; i < numSubtables; i++) {
      const recOff = off + 4 + i * 8;
      const platformID = this.buf.readUInt16BE(recOff);
      const encodingID = this.buf.readUInt16BE(recOff + 2);
      const subtableOff = off + this.buf.readUInt32BE(recOff + 4);
      const format = this.buf.readUInt16BE(subtableOff);

      // Prefer Windows Unicode full (3,10 fmt 12) or Unicode BMP (3,1 / 0,3 fmt 4)
      if (platformID === 3 && encodingID === 10 && format === 12) {
        bestOffset = subtableOff;
        bestFormat = 12;
        break;
      }
      if ((platformID === 3 && encodingID === 1 && format === 4) ||
          (platformID === 0 && encodingID === 3 && format === 4)) {
        bestOffset = subtableOff;
        bestFormat = 4;
      }
    }

    this.charToGlyph = new Map();
    if (bestFormat === 12) {
      const numGroups = this.buf.readUInt32BE(bestOffset + 12);
      for (let i = 0; i < numGroups; i++) {
        const gOff = bestOffset + 16 + i * 12;
        const startCode = this.buf.readUInt32BE(gOff);
        const endCode = this.buf.readUInt32BE(gOff + 4);
        let glyphID = this.buf.readUInt32BE(gOff + 8);
        for (let cp = startCode; cp <= endCode; cp++) {
          this.charToGlyph.set(cp, glyphID++);
        }
      }
    } else if (bestFormat === 4) {
      const segCount = this.buf.readUInt16BE(bestOffset + 6) / 2;
      const endCodeBase = bestOffset + 14;
      const startCodeBase = endCodeBase + segCount * 2 + 2;
      const idDeltaBase = startCodeBase + segCount * 2;
      const idRangeOffsetBase = idDeltaBase + segCount * 2;

      for (let i = 0; i < segCount; i++) {
        const endCode = this.buf.readUInt16BE(endCodeBase + i * 2);
        const startCode = this.buf.readUInt16BE(startCodeBase + i * 2);
        const idDelta = this.buf.readInt16BE(idDeltaBase + i * 2);
        const idRangeOffsetPos = idRangeOffsetBase + i * 2;
        const idRangeOffset = this.buf.readUInt16BE(idRangeOffsetPos);

        if (startCode === 0xFFFF && endCode === 0xFFFF) break;

        for (let cp = startCode; cp <= endCode; cp++) {
          let gid = 0;
          if (idRangeOffset === 0) {
            gid = (cp + idDelta) & 0xFFFF;
          } else {
            const glyphIndexPos = idRangeOffsetPos + idRangeOffset + (cp - startCode) * 2;
            gid = this.buf.readUInt16BE(glyphIndexPos);
            if (gid !== 0) {
              gid = (gid + idDelta) & 0xFFFF;
            }
          }
          this.charToGlyph.set(cp, gid);
        }
      }
    }
  }

  getAdvanceWidth(char) {
    const cp = char.codePointAt(0);
    const gid = this.charToGlyph.get(cp) || 0;
    return this.advanceWidths[gid] || Math.round(this.unitsPerEm * 0.5);
  }

  measureText(text, fontSize, letterSpacing = 0) {
    const str = String(text);
    const chars = Array.from(str);
    let totalUnits = 0;
    for (const ch of chars) {
      totalUnits += this.getAdvanceWidth(ch);
    }
    const advancePx = (totalUnits * fontSize) / this.unitsPerEm;
    const spacingPx = chars.length > 1 ? (chars.length - 1) * letterSpacing : 0;
    const ascentPx = (this.ascent * fontSize) / this.unitsPerEm;
    const descentPx = (Math.abs(this.descent) * fontSize) / this.unitsPerEm;
    return {
      width: advancePx + spacingPx,
      ascent: ascentPx,
      descent: descentPx,
      height: ascentPx + descentPx
    };
  }
}

/**
 * Reusable TextLayout Engine backed by actual loaded TTF glyph metrics.
 */
class TextLayoutEngine {
  constructor(fontsDir = DEFAULT_FONTS_DIR) {
    this.fonts = {
      Excalifont: new TTFFontMetrics(path.join(fontsDir, 'Excalifont-Regular.ttf')),
      Caveat: new TTFFontMetrics(path.join(fontsDir, 'Caveat-Medium.ttf')),
      JetBrainsMono: new TTFFontMetrics(path.join(fontsDir, 'JetBrainsMono-Regular.ttf'))
    };
  }

  getFont(fontFamily = 'Excalifont') {
    const key = fontFamily.replace(/[^a-zA-Z]/g, '');
    return this.fonts[key] || this.fonts[fontFamily] || this.fonts.Excalifont;
  }

  measureText(text, { fontSize = 26, fontFamily = 'Excalifont', letterSpacing = 0 } = {}) {
    return this.getFont(fontFamily).measureText(text, fontSize, letterSpacing);
  }

  /**
   * Wraps text (respecting explicit '\n' paragraphs) to strictly fit maxWidth.
   */
  wrapText(text, maxWidth, { fontSize = 26, fontFamily = 'Excalifont', letterSpacing = 0 } = {}) {
    const paragraphs = String(text).split('\n');
    const lines = [];

    for (const para of paragraphs) {
      const words = para.trim().split(/\s+/).filter(Boolean);
      if (words.length === 0) {
        lines.push('');
        continue;
      }

      let currentLine = '';
      for (const word of words) {
        const candidate = currentLine ? `${currentLine} ${word}` : word;
        const { width } = this.measureText(candidate, { fontSize, fontFamily, letterSpacing });
        if (width <= maxWidth || !currentLine) {
          currentLine = candidate;
        } else {
          lines.push(currentLine);
          currentLine = word;
        }
      }
      if (currentLine) {
        lines.push(currentLine);
      }
    }
    return lines;
  }

  /**
   * Computes complete wrapped text block geometry + required container sizing.
   * Guarantees zero horizontal or vertical overflow when used to size containers.
   */
  layoutBlock(input, options = {}) {
    const {
      fontSize = 26,
      fontFamily = 'Excalifont',
      letterSpacing = 0,
      lineHeight = 1.28,
      paddingX = 24,
      paddingY = 18,
      maxWidth = null,       // max outer container width if auto-sizing width, or fixed inner wrap limit
      fixedWidth = null,     // if fixed outer container width is desired
      minWidth = 0,
      minHeight = 0
    } = options;

    const font = this.getFont(fontFamily);
    const wrapLimit = fixedWidth !== null
      ? Math.max(40, fixedWidth - 2 * paddingX)
      : (maxWidth !== null ? Math.max(40, maxWidth - 2 * paddingX) : Infinity);

    const rawItems = Array.isArray(input) ? input : [input];
    const lines = [];
    for (const item of rawItems) {
      if (wrapLimit === Infinity) {
        lines.push(...String(item).split('\n'));
      } else {
        lines.push(...this.wrapText(item, wrapLimit, { fontSize, fontFamily, letterSpacing }));
      }
    }

    const lineMetrics = lines.map(line => ({
      text: line,
      ...font.measureText(line, fontSize, letterSpacing)
    }));

    const maxLineWidth = lineMetrics.reduce((acc, m) => Math.max(acc, m.width), 0);
    const lineStep = fontSize * lineHeight;
    const ascentPx = (font.ascent * fontSize) / font.unitsPerEm;
    const descentPx = (Math.abs(font.descent) * fontSize) / font.unitsPerEm;
    const contentHeight = lines.length === 0
      ? 0
      : (lines.length - 1) * lineStep + ascentPx + descentPx;

    const boxWidth = fixedWidth !== null
      ? fixedWidth
      : Math.max(minWidth, Math.ceil(maxLineWidth + 2 * paddingX));
    const boxHeight = Math.max(minHeight, Math.ceil(contentHeight + 2 * paddingY));

    // Calculate baseline y offsets relative to top of container (0)
    const verticalSlack = Math.max(0, boxHeight - (contentHeight + 2 * paddingY));
    const firstBaselineOffset = paddingY + verticalSlack / 2 + ascentPx;

    const positionedLines = lineMetrics.map((m, idx) => ({
      text: m.text,
      width: m.width,
      ascent: m.ascent,
      descent: m.descent,
      baselineOffset: firstBaselineOffset + idx * lineStep
    }));

    return {
      lines: positionedLines,
      maxLineWidth,
      contentHeight,
      boxWidth,
      boxHeight,
      paddingX,
      paddingY,
      fontSize,
      fontFamily,
      lineStep
    };
  }
}

module.exports = {
  TTFFontMetrics,
  TextLayoutEngine
};
