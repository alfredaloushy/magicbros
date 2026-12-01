// Run the pinned upstream animation processor on our existing Aseprite exports.
// No motion is generated here. Originals and their timing remain unchanged.
import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { deflateSync } from 'node:zlib';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const upstream = resolve(root, '.cache/pixelate');
const { pixelateAnimationFrames, estimateAnimationOutputSize } = await import(
  pathToFileURL(resolve(upstream, 'packages/pixel-core/src/pixel-art.ts')).href
);

// Same ImageData shim used by upstream's deterministic Node comparisons.
globalThis.ImageData = class ImageData {
  constructor(data, width, height) {
    this.data = data;
    this.width = width;
    this.height = height;
  }
};

const exportsDir = resolve(root, 'projects/art-animation/exports/characters');
const outputDir = resolve(exportsDir, 'pixelate-trial');
const reviewDir = resolve(root, '.cache/pixelate-trial');
mkdirSync(outputDir, { recursive: true });
mkdirSync(reviewDir, { recursive: true });

function image(width, height) {
  return new ImageData(new Uint8ClampedArray(width * height * 4), width, height);
}
function ffmpeg(args, input) {
  const result = spawnSync('ffmpeg', ['-v', 'error', '-threads', '1', ...args],
    { input, maxBuffer: 128 * 1024 * 1024 });
  if (result.error) throw result.error;
  assert.equal(result.status, 0, result.stderr.toString());
  return result.stdout;
}
function readPng(path) {
  const pam = ffmpeg(['-i', path, '-frames:v', '1', '-pix_fmt', 'rgba', '-c:v', 'pam', '-threads', '1', '-f', 'image2pipe', 'pipe:1']);
  const end = pam.indexOf('ENDHDR\n') + 7;
  assert(end >= 7);
  const header = pam.subarray(0, end).toString();
  const width = Number(header.match(/WIDTH (\d+)/)[1]);
  const height = Number(header.match(/HEIGHT (\d+)/)[1]);
  assert.equal(pam.length - end, width * height * 4);
  return new ImageData(new Uint8ClampedArray(pam.subarray(end)), width, height);
}
// Minimal lossless RGBA PNG writer; decode each export independently with FFmpeg.
function crc32(data) {
  let crc = 0xffffffff;
  for (const byte of data) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  return (crc ^ 0xffffffff) >>> 0;
}
function pngBytes(source) {
  const chunk = (name, data) => {
    const typeAndData = Buffer.concat([Buffer.from(name), data]);
    const size = Buffer.alloc(4); size.writeUInt32BE(data.length);
    const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(typeAndData));
    return Buffer.concat([size, typeAndData, crc]);
  };
  const header = Buffer.alloc(13);
  header.writeUInt32BE(source.width, 0); header.writeUInt32BE(source.height, 4);
  header[8] = 8; header[9] = 6;
  const rows = Buffer.alloc((source.width * 4 + 1) * source.height);
  for (let y = 0; y < source.height; y++) {
    rows.set(source.data.subarray(y * source.width * 4, (y + 1) * source.width * 4), y * (source.width * 4 + 1) + 1);
  }
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', header),
    chunk('IDAT', deflateSync(rows)), chunk('IEND', Buffer.alloc(0))]);
}
function writePng(path, source) {
  writeFileSync(path, pngBytes(source));
  const decoded = readPng(path);
  assert.equal(decoded.width, source.width);
  assert.equal(decoded.height, source.height);
  assert.deepEqual(decoded.data, source.data);
}
function blit(source, target, left, top) {
  for (let y = 0; y < source.height; y++) {
    target.data.set(source.data.subarray(y * source.width * 4, (y + 1) * source.width * 4),
      ((top + y) * target.width + left) * 4);
  }
}
function crop(source, rect) {
  assert(rect.x >= 0 && rect.y >= 0 && rect.x + rect.w <= source.width && rect.y + rect.h <= source.height);
  const target = image(rect.w, rect.h);
  for (let y = 0; y < rect.h; y++) {
    const start = ((rect.y + y) * source.width + rect.x) * 4;
    target.data.set(source.data.subarray(start, start + rect.w * 4), y * rect.w * 4);
  }
  return target;
}
function sheet(frames) {
  const target = image(frames[0].width * frames.length, frames[0].height);
  frames.forEach((frame, index) => blit(frame, target, index * frame.width, 0));
  return target;
}
function encodeGif(path, frames, durations) {
  const dir = mkdtempSync(resolve(reviewDir, 'gif-'));
  const concat = [];
  frames.forEach((frame, index) => {
    writeFileSync(resolve(dir, `${index}.png`), pngBytes(frame));
    concat.push(`file '${index}.png'`, 'option framerate 100', `duration ${durations[index] / 1000}`);
  });
  concat.push(`file '${frames.length - 1}.png'`, 'option framerate 100');
  writeFileSync(resolve(dir, 'frames.txt'), concat.join('\n') + '\n');
  ffmpeg(['-y', '-f', 'concat', '-safe', '0', '-i', resolve(dir, 'frames.txt'),
    '-filter_complex', '[0:v]split[a][b];[a]palettegen=reserve_transparent=1[p];[b][p]paletteuse=dither=none:alpha_threshold=128',
    '-frames:v', String(frames.length), '-fps_mode', 'vfr', '-loop', '0',
    '-final_delay', String(durations.at(-1) / 10), path]);
}
// Make a comparable 256px nearest-neighbour view, with a checkerboard for alpha.
function reviewFrame(source) {
  const target = image(256, 256);
  for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) {
    const from = (Math.floor(y * source.height / 256) * source.width + Math.floor(x * source.width / 256)) * 4;
    const to = (y * 256 + x) * 4;
    const bg = ((x >> 4) + (y >> 4)) % 2 ? 44 : 30;
    const alpha = source.data[from + 3] / 255;
    for (let c = 0; c < 3; c++) target.data[to + c] = Math.round(source.data[from + c] * alpha + bg * (1 - alpha));
    target.data[to + 3] = 255;
  }
  return target;
}

const report = { upstream: 'nickpeanutai/pixelate', revision: 'e8525a28dd6da71fc21aed47d82f9737e5f16fe4',
  description: 'Existing draft motion, processed with the upstream fixed-grid animation function. No generated motion or Bevy integration.',
  clips: [] };

for (const clip of ['idle', 'run']) {
  const stem = `red-mage-${clip}-v1`;
  const atlas = JSON.parse(readFileSync(resolve(exportsDir, `${stem}.json`), 'utf8'));
  const sourceSheet = readPng(resolve(exportsDir, `${stem}.png`));
  assert.equal(sourceSheet.width, atlas.meta.size.w);
  assert.equal(sourceSheet.height, atlas.meta.size.h);
  const sources = atlas.frames.map((frame) => crop(sourceSheet, frame.frame));
  assert.equal(sources.length, clip === 'idle' ? 4 : 8);
  const durations = atlas.frames.map((frame) => frame.duration);
  assert(durations.every((duration) => Number.isFinite(duration) && duration > 0));
  const results = [];
  const clipReport = { clip, frames: sources.length, durationsMs: durations,
    estimate: estimateAnimationOutputSize(sources, 24), variants: [] };
  // One shared palette across every frame in this clip, as in the video UI.
  for (const size of [64, 128]) {
    const result = pixelateAnimationFrames(sources, size, size, 24);
    assert.equal(result.frames.length, sources.length);
    const name = `red-mage-${clip}-pixelate-${size}`;
    const combined = sheet(result.frames);
    writePng(resolve(outputDir, `${name}.png`), combined);
    encodeGif(resolve(outputDir, `${name}.gif`), result.frames, durations);
    const pivot = atlas.meta.slices[0].keys[0].pivot;
    const metadata = {
      frames: result.frames.map((frame, index) => ({ filename: `${clip}-${index}`,
        frame: { x: index * size, y: 0, w: size, h: size }, rotated: false, trimmed: false,
        spriteSourceSize: { x: 0, y: 0, w: size, h: size }, sourceSize: { w: size, h: size },
        duration: durations[index] })),
      meta: { image: `${name}.png`, format: 'RGBA8888', size: { w: combined.width, h: combined.height },
        scale: '1', frameTags: [{ name: clip, from: 0, to: sources.length - 1, direction: 'forward' }],
        slices: [{ name: 'feet', keys: [{ frame: 0, bounds: { x: 0, y: 0, w: size, h: size },
          pivot: { x: pivot.x * size / sources[0].width, y: pivot.y * size / sources[0].height } }] }],
        pixelate: { revision: report.revision, palette: result.palette, source: `../${stem}.png`,
          sourceFrameSize: { w: sources[0].width, h: sources[0].height },
          note: 'Fixed full-frame grid; inherited feet pivot scaled without per-frame recentering. Draft, awaiting visual review.' } }
    };
    writeFileSync(resolve(outputDir, `${name}.json`), JSON.stringify(metadata, null, 2) + '\n');
    assert.deepEqual(metadata.frames.map((frame) => frame.duration), durations);
    const colors = new Set();
    for (const frame of result.frames) for (let p = 0; p < frame.data.length; p += 4) {
      assert(frame.data[p + 3] === 0 || frame.data[p + 3] === 255);
      if (frame.data[p + 3]) colors.add(`${frame.data[p]},${frame.data[p + 1]},${frame.data[p + 2]}`);
    }
    assert(colors.size <= 24);
    clipReport.variants.push({ size, colors: colors.size, palette: result.palette });
    results.push(result.frames);
  }
  // Comparison order: original draft | Pixelate 64 | Pixelate 128.
  const comparisons = sources.map((source, index) => {
    const target = image(768, 256);
    [source, results[0][index], results[1][index]].forEach((frame, column) => blit(reviewFrame(frame), target, column * 256, 0));
    return target;
  });
  encodeGif(resolve(reviewDir, `${clip}-comparison.gif`), comparisons, durations);
  writePng(resolve(reviewDir, `${clip}-comparison.png`), comparisons[0]);
  // Opaque green frame sequence for a browser-supported source-video trial.
  const videoDir = resolve(reviewDir, `${clip}-video-frames`);
  mkdirSync(videoDir, { recursive: true });
  const concat = [];
  sources.forEach((source, index) => {
    const target = image(512, 512);
    for (let y = 0; y < 512; y++) for (let x = 0; x < 512; x++) {
      const from = (Math.floor(y / 4) * 128 + Math.floor(x / 4)) * 4;
      const to = (y * 512 + x) * 4;
      const alpha = source.data[from + 3] / 255;
      target.data[to] = Math.round(source.data[from] * alpha);
      target.data[to + 1] = Math.round(source.data[from + 1] * alpha + 255 * (1 - alpha));
      target.data[to + 2] = Math.round(source.data[from + 2] * alpha);
      target.data[to + 3] = 255;
    }
    const file = `${String(index).padStart(2, '0')}.png`;
    writePng(resolve(videoDir, file), target);
    concat.push(`file '${file}'`, `duration ${durations[index] / 1000}`);
  });
  concat.push(`file '${String(sources.length - 1).padStart(2, '0')}.png'`);
  writeFileSync(resolve(videoDir, 'frames.txt'), concat.join('\n') + '\n');
  report.clips.push(clipReport);
}
writeFileSync(resolve(outputDir, 'trial-report.json'), JSON.stringify(report, null, 2) + '\n');
console.log(`Validated PNG round-trips, frame counts, original timing, <=24 colours, binary alpha and atlas bounds.\nExports: ${outputDir}\nComparisons and video frames: ${reviewDir}`);
