import { mkdir, readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const here = dirname(fileURLToPath(import.meta.url));
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

async function generate(name, app) {
  const root = join(here, '../../apps', app);
  const svg = await readFile(join(here, name + '.svg'), 'utf8');
  const background = svg.match(/<rect id="background"[^>]*\/>/)?.[0];
  if (!background) throw new Error('Missing background in ' + name);

  // Keep the gradient full bleed. Scale only the artwork around (128, 128).
  function render(scale, transparent = false) {
    const transform = `translate(128 128) scale(${scale}) translate(-128 -128)`;
    const source = svg
      .replace(background, (transparent ? '' : background) + `<g transform="${transform}">`)
      .replace('</svg>', '</g></svg>');
    const raster = sharp(Buffer.from(source), { density: 360 });
    if (!transparent) raster.removeAlpha();
    return raster.png().toBuffer();
  }
  const square = await render(1);
  const maskable = await render(0.9);

  async function save(source, size, path, rounded = false) {
    const destination = join(root, path);
    await mkdir(dirname(destination), { recursive: true });
    const icon = sharp(source).resize(size);
    if (rounded) {
      const mask = Buffer.from(`<svg width="${size}" height="${size}" viewBox="0 0 100 100">
        <rect width="100" height="100" rx="23"/>
      </svg>`);
      icon.composite([{ input: mask, blend: 'dest-in' }]);
    }
    await icon.png({ compressionLevel: 9 }).toFile(destination);
  }

  await save(square, 48, 'web/favicon.png', true);
  if (app === 'driver_app') {
    await save(square, 256, '../../packages/giaohang_mobile/assets/images/driver_auth_mark.png', true);
  }
  const manifest = JSON.parse(await readFile(join(root, 'web/manifest.json')));
  for (const { src, sizes, purpose } of manifest.icons) {
    const size = parseInt(sizes, 10);
    const source = purpose === 'maskable' ? maskable : square;
    await save(source, size, join('web', src));
  }
  if (app === 'operations_web') return;

  const catalog = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  const { images } = JSON.parse(await readFile(join(root, catalog, 'Contents.json')));
  const done = new Set();
  for (const { filename, size, scale } of images) {
    if (done.has(filename)) continue;
    await save(square, parseFloat(size) * parseInt(scale, 10), join(catalog, filename));
    done.add(filename);
  }

  // Android displays the middle 72 dp of a 108 dp adaptive layer.
  const layer = await render(72 / 108, true);
  for (const [density, factor] of Object.entries(densities)) {
    const res = 'android/app/src/main/res/';
    await save(square, 48 * factor, res + 'mipmap-' + density + '/ic_launcher.png', true);
    await save(layer, 108 * factor, res + 'drawable-' + density + '/ic_launcher_foreground.png');
  }
}

await generate('customer', 'customer_app');
await generate('driver', 'driver_app');
await generate('operations', 'operations_web');
