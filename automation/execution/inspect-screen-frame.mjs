import { execFileSync } from 'node:child_process';
import { inflateSync } from 'node:zlib';

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

function inspectPng(png) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  if (!png.subarray(0, 8).equals(signature)) throw new Error('ADB did not return a PNG screen frame.');
  let width;
  let height;
  let bitDepth;
  let colorType;
  let interlace;
  const imageChunks = [];
  for (let offset = 8; offset + 12 <= png.length;) {
    const length = png.readUInt32BE(offset);
    const type = png.toString('ascii', offset + 4, offset + 8);
    const dataStart = offset + 8;
    const dataEnd = dataStart + length;
    if (dataEnd + 4 > png.length) throw new Error('ADB screen PNG is truncated.');
    if (type === 'IHDR') {
      width = png.readUInt32BE(dataStart);
      height = png.readUInt32BE(dataStart + 4);
      bitDepth = png[dataStart + 8];
      colorType = png[dataStart + 9];
      interlace = png[dataStart + 12];
    }
    if (type === 'IDAT') imageChunks.push(png.subarray(dataStart, dataEnd));
    offset = dataEnd + 4;
    if (type === 'IEND') break;
  }
  const channelsByType = new Map([[0, 1], [2, 3], [4, 2], [6, 4]]);
  const channels = channelsByType.get(colorType);
  if (!width || !height || bitDepth !== 8 || !channels || interlace !== 0 || !imageChunks.length) {
    throw new Error('ADB screen PNG encoding is not supported by the privacy-safe preflight inspector.');
  }
  const stride = width * channels;
  const inflated = inflateSync(Buffer.concat(imageChunks));
  if (inflated.length !== (stride + 1) * height) throw new Error('ADB screen PNG has an unexpected scanline length.');
  const prior = Buffer.alloc(stride);
  const current = Buffer.alloc(stride);
  let nonBlack = 0;
  let sampled = 0;
  let sourceOffset = 0;
  for (let y = 0; y < height; y += 1) {
    const filter = inflated[sourceOffset++];
    for (let x = 0; x < stride; x += 1) {
      const raw = inflated[sourceOffset++];
      const left = x >= channels ? current[x - channels] : 0;
      const above = prior[x];
      const upperLeft = x >= channels ? prior[x - channels] : 0;
      let predictor = 0;
      if (filter === 1) predictor = left;
      else if (filter === 2) predictor = above;
      else if (filter === 3) predictor = Math.floor((left + above) / 2);
      else if (filter === 4) predictor = paeth(left, above, upperLeft);
      else if (filter !== 0) throw new Error('ADB screen PNG uses an unsupported filter.');
      current[x] = (raw + predictor) & 0xff;
    }
    for (let x = 0; x < width; x += 4) {
      const index = x * channels;
      const gray = current[index];
      const red = colorType === 0 || colorType === 4 ? gray : current[index];
      const green = colorType === 0 || colorType === 4 ? gray : current[index + 1];
      const blue = colorType === 0 || colorType === 4 ? gray : current[index + 2];
      const alpha = colorType === 4 ? current[index + 1] : colorType === 6 ? current[index + 3] : 255;
      sampled += 1;
      if (alpha > 16 && Math.max(red, green, blue) > 18) nonBlack += 1;
    }
    current.copy(prior);
  }
  const nonBlackRatio = sampled ? nonBlack / sampled : 0;
  return { width, height, sampledPixels: sampled, nonBlackRatio, blackFrame: nonBlackRatio < 0.005 };
}

const [adbPath, serial] = process.argv.slice(2);
if (!adbPath || !serial) {
  console.error('Usage: node inspect-screen-frame.mjs <adb-path> <serial>');
  process.exit(2);
}
try {
  const png = execFileSync(adbPath, ['-s', serial, 'exec-out', 'screencap', '-p'], {
    encoding: 'buffer', maxBuffer: 32 * 1024 * 1024, windowsHide: true,
  });
  console.log(JSON.stringify(inspectPng(png)));
} catch (error) {
  const message = String(error?.stderr ?? error?.message ?? 'Screen frame could not be inspected.')
    .split(/\r?\n/)[0].slice(0, 160);
  console.error(JSON.stringify({ error: message }));
  process.exit(2);
}
