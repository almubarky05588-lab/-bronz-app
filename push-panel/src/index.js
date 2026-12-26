// لوحة برونز — إشعارات OneSignal + منشئ الرئيسية (قطع حرة) + البوب اب + رفع الصور.
// مفتاح OneSignal لا يُحفظ هنا: يرسله جوال صاحب المتجر مع كل إرسال.
// الإعدادات والصور تُحفظ في KV (CONFIG) ويقرأها التطبيق من /config.
import PAGE from './page.html';
import BRANDS_SEED from './brands_seed.json';

const APP_ID = 'da1ab6c7-deb4-458e-bfcb-6e41e150d686';
const STORE_HOST = 'bronz-sa.com';

// أقسام المتجر (نفس lib/core/catalog.dart في التطبيق)
const CATS = [
  [636667848, 'عطور رجالية'], [2011162313, 'عطور نسائية'], [886820816, 'للجنسين'],
  [1783479303, 'عطور الجسم'], [781738507, 'العود والبخور'], [952945814, 'مستحضرات التجميل'],
  [1935632650, 'أحمر الشفاه'], [666982592, 'كريم أساس'], [1723150419, 'الماسكرا'],
  [971641143, 'طلاء الأظافر'], [1590276103, 'أدوات المكياج'], [1860677013, 'العناية'],
  [2020370844, 'السيروم'], [111210193, 'عطور الشعر'], [138908188, 'عطور بديلة'],
  [769323888, 'العدسات'], [315372818, 'الرموش'],
].map(([id, name]) => ({ id, name }));
const catName = (id) => (CATS.find((c) => c.id === Number(id)) || {}).name || '';

const SPECIAL = ['offers', 'latest', 'best', 'rated'];
const SPECIAL_NAME = { offers: 'العروض', latest: 'وصل حديثًا', best: 'الأكثر مبيعًا', rated: 'الأعلى تقييمًا' };
const LINKS = ['none', ...SPECIAL, 'category', 'product', 'url'];

const catIcon = (id) => ({ label: catName(id), image: '', link: { to: 'category', value: String(id) } });

const DEFAULT_BLOCKS = [
  { type: 'banners' },
  { type: 'features' },
  {
    type: 'circles', rows: 1, title: '',
    items: [
      { label: 'العروض', image: '', link: { to: 'offers', value: '' } },
      { label: 'وصل حديثًا', image: '', link: { to: 'latest', value: '' } },
      ...[636667848, 2011162313, 886820816, 781738507, 952945814, 1860677013, 111210193, 138908188, 769323888, 315372818].map(catIcon),
    ],
  },
  { type: 'products', source: 'latest', title: 'وصل حديثًا', style: 'rail', limit: 10 },
  { type: 'products', source: 'best', title: 'الأكثر مبيعًا ⭐', style: 'rail', limit: 10 },
  { type: 'products', source: 'offers', title: 'أقوى العروض 🔥', style: 'grid', limit: 6 },
  ...[636667848, 2011162313, 781738507, 952945814, 1860677013]
    .map((id) => ({ type: 'products', source: 'category', id, title: catName(id), style: 'rail', limit: 10 })),
];

// نهاية حملة العروض الافتراضية (الجمعة البيضاء) — تتغيّر من اللوحة
const DEFAULT_SALE_END = '2026-11-25T23:59:59+03:00';

const DEFAULT_POPUP = { active: false, id: '', image: '', title: '', body: '', button: 'تسوّق الآن', open: 'offers', value: '', freq: 'once' };

const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
  'access-control-allow-headers': 'content-type, x-key, x-pin',
};

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === 'OPTIONS') return new Response(null, { headers: CORS });
    try {
      if (url.pathname === '/config' && req.method === 'GET') return await getConfig(env);
      if (url.pathname === '/config' && req.method === 'POST') return await saveConfig(req, env);
      if (url.pathname === '/upload' && req.method === 'POST') return await upload(req, env, url);
      if (url.pathname === '/brands' && req.method === 'GET') return json(await loadBrands(env), 200, { 'cache-control': 'no-store' });
      if (url.pathname === '/brands' && req.method === 'POST') return await saveBrands(req, env);
      if (url.pathname === '/pnames' && req.method === 'POST') return await productNames(req, env);
      if (url.pathname === '/resolve' && req.method === 'GET') return json({ url: await resolveLink(url.searchParams.get('url') || '') });
      if (url.pathname.startsWith('/m/') && req.method === 'GET') return await media(env, url);
      if (url.pathname === '/meta' && req.method === 'GET') return json({ cats: CATS });
      if (url.pathname === '/og' && req.method === 'GET') return await ogImage(url);
      if (url.pathname === '/send' && req.method === 'POST') return await send(req, env);
      if (url.pathname === '/key' && req.method === 'POST') return await saveKey(req, env);
      if (url.pathname === '/watch' && req.method === 'POST') return await watch(req, env);
      if (url.pathname === '/orders/watch' && req.method === 'POST') return await orderWatch(req, env);
      if (url.pathname === '/orders/unwatch' && req.method === 'POST') return await orderUnwatch(req, env);
      if (url.pathname === '/auto' && req.method === 'GET') return await autoStatus(env);
      if (url.pathname === '/aff/request' && req.method === 'POST') return await affRequest(req, env);
      if (url.pathname === '/aff/status' && req.method === 'GET') return await affStatus(env, url);
      if (url.pathname === '/aff/list' && req.method === 'GET') return await affList(req, env);
      if (url.pathname === '/aff/decide' && req.method === 'POST') return await affDecide(req, env);
    } catch (e) {
      return json({ error: String(e) }, 500);
    }
    return new Response(PAGE, {
      headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' },
    });
  },

  // كل 5 دقائق: حالات طلبات العملاء
  // كل ساعة: تذكير السلال المتروكة + فحص المنتجات اللي طلب العملاء التنبيه عند توفّرها
  async scheduled(event, env, ctx) {
    if (event.cron === '*/5 * * * *') {
      ctx.waitUntil(orderCheck(env, event.scheduledTime));
      return;
    }
    ctx.waitUntil(Promise.allSettled([cartReminders(env, event.scheduledTime), stockCheck(env)]));
  },
};

// ───────── الإعدادات ─────────

/** يحوّل الصيغة القديمة (circles/rails) إلى قطع. */
function migrate(old) {
  const blocks = [{ type: 'banners' }, { type: 'features' }];
  if (Array.isArray(old.circles)) {
    blocks.push({
      type: 'circles', rows: 1, title: '',
      items: old.circles.filter((c) => !c.hidden).map((c) => ({
        label: c.label || (c.type === 'category' ? catName(c.id) : SPECIAL_NAME[c.type] || ''),
        image: c.image || '',
        link: c.type === 'category' ? { to: 'category', value: String(c.id) } : { to: c.type, value: '' },
      })),
    });
  }
  (old.rails || []).forEach((r) => blocks.push({
    type: 'products', source: r.type === 'category' ? 'category' : r.type, id: r.id,
    title: r.title || '', style: r.style || 'rail', limit: r.limit || 10, hidden: !!r.hidden,
  }));
  return blocks;
}

async function loadConfig(env) {
  const raw = await env.CONFIG.get('config');
  let c = {};
  try { c = raw ? JSON.parse(raw) : {}; } catch { c = {}; }
  const blocks = Array.isArray(c.blocks) ? c.blocks : (c.circles || c.rails ? migrate(c) : DEFAULT_BLOCKS);
  const saleEnd = typeof c.saleEnd === 'string' ? c.saleEnd : DEFAULT_SALE_END;
  const minVersion = typeof c.minVersion === 'string' ? c.minVersion : '';
  return { v: c.v || 0, blocks, popup: { ...DEFAULT_POPUP, ...(c.popup || {}) }, saleEnd, minVersion, samples1: !!c.samples1, samples2: !!c.samples2, samples3: !!c.samples3, banners1: !!c.banners1, order2: !!c.order2, order3: !!c.order3, order4: !!c.order4, order5: !!c.order5, order6: !!c.order6, order7: !!c.order7, order8: !!c.order8 };
}

// قسم «العيّنات» — يُضاف مرة وحدة أعلى الرئيسية (بعدها يتحكم فيه من اللوحة: نقل/إخفاء/حذف)
const SAMPLES_IDS = [1881540539, 1666543021, 253275055, 1491454632, 542193332, 859455164];
async function ensureSamplesBlock(env, c) {
  if (c.samples2) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.samples2) { c.samples2 = true; return c; }
  // التطبيق يقرأ الرابط كرقم منتج مباشرة (روابط ?product_id= ما تنفهم)
  const ids = SAMPLES_IDS.map(String);
  const isSamples = (b) => b.source === 'custom' && (b.links || []).some((l) => String(l).includes('1881540539'));
  c.blocks.forEach((b) => { if (isSamples(b)) b.links = ids; });
  const block = (title, style) => ({ type: 'products', source: 'custom', id: 0, title, style, limit: 10, links: ids });
  if (!c.blocks.some(isSamples)) {
    const at = c.blocks.findIndex((b) => b.type === 'products');
    c.blocks.splice(at < 0 ? c.blocks.length : at, 0, block('جرّب قبل ما تشتري 🧪', 'rail'));
  }
  // وقسم ثاني آخر الرئيسية
  if (c.blocks.filter(isSamples).length < 2) c.blocks.push(block('العيّنات — عيّنة 5 مل بـ 25 ريال', 'grid'));
  c.samples2 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, v: Date.now() }));
  return c;
}

// تصحيح: شيل قسم العيّنات اللي انضاف آخر الرئيسية (يكفي اللي فوق)
async function dropBottomSamples(env, c) {
  if (c.samples3) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.samples3) { c.samples3 = true; return c; }
  c.blocks = c.blocks.filter((b) => !(b.source === 'custom' && String(b.title || '').startsWith('العيّنات —')));
  c.samples3 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, v: Date.now() }));
  return c;
}

// مرة وحدة: بانرات المتجر فوق أقسامها (مثل الموقع) + «جرّب قبل ما تشتري» تحت العود والبخور
const STORE_BANNERS = [
  { before: (b) => b.source === 'best', image: 'https://cdn.files.salla.network/other/320693818/3c151976-418e-40e0-9a13-2a1df81e192f-standard.webp', link: { to: 'best', value: '' } },
  { before: (b) => b.source === 'category' && Number(b.id) === 636667848, image: 'https://cdn.files.salla.network/other/320693818/5fd8fc08-5dec-4174-a1c8-a0b600992cb6-standard.webp', link: { to: 'category', value: '636667848' } },
  { before: (b) => b.source === 'category' && Number(b.id) === 2011162313, image: 'https://cdn.files.salla.network/other/320693818/448e3bae-1eaf-42ea-b57d-6810a084db49-standard.webp', link: { to: 'category', value: '2011162313' } },
  { before: (b) => b.source === 'category' && Number(b.id) === 952945814, image: 'https://cdn.salla.sa/form-builder/xzDZizy1WfONQ16QvgV2ygriLXJqqQLzTaQuTLw4.png', link: { to: 'category', value: '952945814' } },
  { before: (b) => b.source === 'category' && Number(b.id) === 1860677013, image: 'https://cdn.salla.sa/form-builder/ZwGViJlHnRD9iIZaRtJokHA72xGj7kAO6ZYOd6FA.png', link: { to: 'category', value: '1860677013' } },
];
async function addStoreBanners(env, c) {
  if (c.banners1) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.banners1) { c.banners1 = true; return c; }
  const isSamples = (b) => b.source === 'custom' && (b.links || []).some((l) => String(l).includes('1881540539'));
  // انقل العيّنات تحت العود والبخور
  const si = c.blocks.findIndex(isSamples);
  if (si >= 0) {
    const [s] = c.blocks.splice(si, 1);
    const oi = c.blocks.findIndex((b) => b.type === 'products' && b.source === 'category' && Number(b.id) === 781738507);
    c.blocks.splice(oi < 0 ? c.blocks.length : oi + 1, 0, s);
  }
  // البانرات فوق أقسامها
  for (const sb of STORE_BANNERS) {
    const i = c.blocks.findIndex((b) => b.type === 'products' && sb.before(b));
    if (i < 0) continue;
    if (i > 0 && c.blocks[i - 1].type === 'banner') continue;
    c.blocks.splice(i, 0, { type: 'banner', hidden: false, image: sb.image, link: sb.link });
  }
  c.banners1 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, v: Date.now() }));
  return c;
}

// مرة وحدة: الأقسام اللي عليها بانرات تحت بعض، بعدها اللي بدون
async function reorderSections(env, c) {
  if (c.order2) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order2) { c.order2 = true; return c; }
  const bl = c.blocks;
  const first = bl.findIndex((b) => b.type === 'products' || b.type === 'banner');
  if (first >= 0) {
    const top = bl.slice(0, first);
    const rest = bl.slice(first);
    const used = new Set();
    const out = [];
    const isCat = (id) => (b) => b.type === 'products' && b.source === 'category' && Number(b.id) === id;
    const isSamples = (b) => b.source === 'custom' && (b.links || []).some((l) => String(l).includes('1881540539'));
    const take = (pred, withBanner) => {
      const i = rest.findIndex((b, k) => !used.has(k) && pred(b));
      if (i < 0) return;
      if (withBanner && i > 0 && rest[i - 1].type === 'banner' && !used.has(i - 1)) { used.add(i - 1); out.push(rest[i - 1]); }
      used.add(i); out.push(rest[i]);
    };
    // بانرات + أقسامها
    take((b) => b.type === 'products' && b.source === 'best', true);
    [636667848, 2011162313, 952945814, 1860677013].forEach((id) => take(isCat(id), true));
    // بدون بانرات
    take((b) => b.type === 'products' && b.source === 'latest');
    take((b) => b.type === 'products' && b.source === 'offers');
    take(isCat(781738507), true);
    take(isSamples);
    rest.forEach((b, k) => { if (!used.has(k)) out.push(b); });
    c.blocks = [...top, ...out];
  }
  c.order2 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, v: Date.now() }));
  return c;
}

// مرة وحدة: الرئيسية بنفس ترتيب الموقع بالضبط (وحذف الأيقونات وأقوى العروض والعود)
async function matchWebOrder(env, c) {
  if (c.order3) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order3) { c.order3 = true; return c; }
  const bl = c.blocks;
  const used = new Set();
  const out = [];
  const take = (pred) => {
    const i = bl.findIndex((b, k) => !used.has(k) && pred(b));
    if (i < 0) return;
    used.add(i); out.push(bl[i]);
  };
  const prod = (pred) => (b) => b.type === 'products' && pred(b);
  const cat = (id) => prod((b) => b.source === 'category' && Number(b.id) === id);
  const banner = (to, val) => (b) => b.type === 'banner' && b.link && b.link.to === to && String(b.link.value || '') === String(val);
  const isSamples = (b) => b.source === 'custom' && (b.links || []).some((l) => String(l).includes('1881540539'));

  take((b) => b.type === 'banners');
  take(banner('best', ''));
  take(prod((b) => b.source === 'best'));
  take(isSamples);
  for (const id of [636667848, 2011162313, 952945814, 1860677013]) {
    take(banner('category', id));
    take(cat(id));
  }
  out.push({ type: 'banner', hidden: false, image: 'https://cdn.salla.sa/form-builder/AcWeXFrynFMALLGZQvZtO3GD3YHrAIsih6pTxum2.jpg', link: { to: 'category', value: '614800860' } });
  take(prod((b) => b.source === 'latest'));
  take((b) => b.type === 'features');
  c.blocks = out;
  c.order3 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: out, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, v: Date.now() }));
  return c;
}

// مرة وحدة: الرئيسية = ترتيب ثيم «رائد» المنشور في الموقع بالضبط
const RAED_HOME = (() => {
  const img = (p) => 'https://cdn.files.salla.network/other/320693818/' + p + '-standard.webp';
  const banner = (image, to, value = '') => ({ type: 'banner', hidden: false, image, link: { to, value: String(value) } });
  const custom = (title, ids) => ({ type: 'products', hidden: false, source: 'custom', id: 0, links: ids.map(String), title, style: 'rail', limit: ids.length });
  const cat = (title, id) => ({ type: 'products', hidden: false, source: 'category', id, links: [], title, style: 'rail', limit: 10 });
  return [
    banner(img('7998b2d0-293c-446a-84e0-e996700b8073'), 'offers'),
    banner(img('3c151976-418e-40e0-9a13-2a1df81e192f'), 'best'),
    custom('الأكثر مبيعا', [1593608017, 729976151, 190662118, 1858893671, 1547345027, 121032217, 654339544, 339473369]),
    banner(img('5fd8fc08-5dec-4174-a1c8-a0b600992cb6'), 'category', 636667848),
    custom('عطور رجالية', [430740277, 1043386385, 221789562, 1581922871]),
    banner(img('448e3bae-1eaf-42ea-b57d-6810a084db49'), 'category', 2011162313),
    custom('عطور نسائية', [1838402026, 857391950, 1015726123, 216523343]),
    custom('عطور للجنسين', [2032312357, 590669112, 581352370, 83570566]),
    cat('العود والبخور', 781738507),
    cat('عطور بديلة بأسعار مميزة', 138908188),
    custom('جرّب قبل ما تشتري', [1666543021, 253275055, 1491454632, 542193332]),
    banner('https://cdn.salla.sa/form-builder/xzDZizy1WfONQ16QvgV2ygriLXJqqQLzTaQuTLw4.png', 'category', 952945814),
    custom('مستحضرات تجميل', [1554033649, 1729122038, 997064948, 1770119659]),
    cat('أحمر الشفاه', 1935632650),
    custom('الماسكرا والرموش', [1717499336, 1631224516, 1483146123, 1996788283]),
    banner('https://cdn.salla.sa/form-builder/ZwGViJlHnRD9iIZaRtJokHA72xGj7kAO6ZYOd6FA.png', 'category', 1860677013),
    custom('مستحضرات عناية', [1561935071, 1737154524, 1474080505, 1879800299]),
    cat('السيروم', 2020370844),
    custom('العدسات اللاصقة', [395821740, 1454178668, 251230245, 1349399251]),
    custom('الأعلى تقييماً من عملائنا', [326478855, 1424803201, 75203763, 19703912]),
    { type: 'products', hidden: false, source: 'latest', id: 0, links: [], title: 'أحدث المنتجات', style: 'rail', limit: 10 },
    banner(img('c8451507-beb5-4d76-8c1d-aba9c3a3e130'), 'offers'),
    { type: 'features', hidden: false },
  ];
})();
async function matchRaedTheme(env, c) {
  if (c.order4) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order4) { c.order4 = true; return c; }
  c.blocks = RAED_HOME.map((b) => JSON.parse(JSON.stringify(b)));
  c.order4 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, v: Date.now() }));
  return c;
}

// مرة وحدة: بانر «ادفع بالطريقة اللي تريحك» تحت بانر «تخفيضات» في أعلى الرئيسية
async function payBannerTop(env, c) {
  if (c.order5) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order5) { c.order5 = true; return c; }
  const isPay = (b) => b.type === 'banner' && String(b.image || '').includes('c8451507');
  const i = c.blocks.findIndex(isPay);
  const pay = i >= 0 ? c.blocks.splice(i, 1)[0] : { type: 'banner', hidden: false, image: 'https://cdn.files.salla.network/other/320693818/c8451507-beb5-4d76-8c1d-aba9c3a3e130-standard.webp', link: { to: 'offers', value: '' } };
  const top = c.blocks.findIndex((b) => b.type === 'banner' && String(b.image || '').includes('7998b2d0'));
  c.blocks.splice(top >= 0 ? top + 1 : 0, 0, pay);
  c.order5 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, order5: true, v: Date.now() }));
  return c;
}

// مرة وحدة: نرجّع بانر «ادفع» مكانه تحت (بعد أحدث المنتجات) مثل الموقع — مع بقاء نسخته فوق
async function payBannerBottom(env, c) {
  if (c.order6) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order6) { c.order6 = true; return c; }
  const pay = { type: 'banner', hidden: false, image: 'https://cdn.files.salla.network/other/320693818/c8451507-beb5-4d76-8c1d-aba9c3a3e130-standard.webp', link: { to: 'offers', value: '' } };
  const li = c.blocks.findIndex((b) => b.type === 'products' && b.source === 'latest');
  const fi = c.blocks.findIndex((b) => b.type === 'features');
  const at = li >= 0 ? li + 1 : fi >= 0 ? fi : c.blocks.length;
  c.blocks.splice(at, 0, pay);
  c.order6 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, order5: true, order6: true, v: Date.now() }));
  return c;
}

// مرة وحدة: الشريط الأسود (المزايا) يرجع فوق تحت البانرين الأولين
async function featuresTop(env, c) {
  if (c.order7) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order7) { c.order7 = true; return c; }
  const fi = c.blocks.findIndex((b) => b.type === 'features');
  const f = fi >= 0 ? c.blocks.splice(fi, 1)[0] : { type: 'features', hidden: false };
  let at = 0;
  while (at < c.blocks.length && c.blocks[at].type === 'banner') at++;
  c.blocks.splice(at, 0, f);
  c.order7 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, order5: true, order6: true, order7: true, v: Date.now() }));
  return c;
}

// مرة وحدة: نشيل بانر «ادفع» المكرر تحت ونخلي اللي فوق بس
async function dropBottomPay(env, c) {
  if (c.order8) return c;
  const raw = await env.CONFIG.get('config');
  let stored = {};
  try { stored = raw ? JSON.parse(raw) : {}; } catch { stored = {}; }
  if (stored.order8) { c.order8 = true; return c; }
  const idx = c.blocks.map((b, i) => (b.type === 'banner' && String(b.image || '').includes('c8451507') ? i : -1)).filter((i) => i >= 0);
  for (const i of idx.slice(1).reverse()) c.blocks.splice(i, 1);
  c.order8 = true;
  await env.CONFIG.put('config', JSON.stringify({ ...stored, blocks: c.blocks, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, order5: true, order6: true, order7: true, order8: true, v: Date.now() }));
  return c;
}

async function getConfig(env) {
  const c = await dropBottomPay(env, await featuresTop(env, await payBannerBottom(env, await payBannerTop(env, await matchRaedTheme(env, await matchWebOrder(env, await reorderSections(env, await addStoreBanners(env, await dropBottomSamples(env, await ensureSamplesBlock(env, await loadConfig(env)))))))))));
  delete c.banners1;
  delete c.order2;
  delete c.order3;
  delete c.order4;
  delete c.order5;
  delete c.order6;
  delete c.order7;
  delete c.order8;
  delete c.samples3;
  delete c.samples1;
  delete c.samples2;
  const b = await loadBrands(env);
  // للتطبيق: الماركات الظاهرة فقط (بدون قائمة غير المربوطة)
  c.brands = b.brands.filter((x) => !x.hidden && x.ids.length).map((x) => ({ en: x.en, ar: x.ar, logo: x.logo, ids: x.ids }));
  return json(c, 200, { 'cache-control': 'no-store' });
}

// ───────── الماركات ─────────

const SEED_V = BRANDS_SEED.v || 1;

/** الماركات المحفوظة — أو القائمة الأولية المطابَقة من منتجات المتجر.
 *  لو صدرت قائمة أولية أحدث: تُدمج الماركات الجديدة والمنتجات غير المربوطة مع تعديلات صاحب المتجر. */
async function loadBrands(env) {
  const raw = await env.CONFIG.get('brands');
  let b = null;
  try { b = raw ? JSON.parse(raw) : null; } catch { b = null; }
  if (!b || !Array.isArray(b.brands)) b = BRANDS_SEED;
  else if ((b.v || 1) < SEED_V) {
    b = mergeSeed(b);
    await env.CONFIG.put('brands', JSON.stringify(b));
  }
  // تصحيح لمرة وحدة: شعارات ديور وشانيل وتوم فورد طلعت كبيرة ومختلفة — ترجع كتابة مثل باقي الماركات
  if (b !== BRANDS_SEED && !b.fixLogos2) {
    (b.brands || []).forEach((x) => { if (/^(DIOR|CHANEL|TOM FORD)$/i.test(String(x.en || '').trim())) x.logo = ''; });
    b.fixLogos2 = true;
    await env.CONFIG.put('brands', JSON.stringify(b));
  }
  return {
    v: SEED_V,
    brands: (b.brands || []).map((x) => ({ en: x.en || '', ar: x.ar || '', logo: x.logo || '', hidden: !!x.hidden, ids: x.ids || [] })),
    unassigned: b.unassigned || [],
  };
}

function mergeSeed(b) {
  const out = { v: SEED_V, fixLogos2: !!b.fixLogos2, brands: b.brands.map((x) => ({ ...x, ids: (x.ids || []).map(Number) })) };
  const key = (x) => String(x.en || x.ar || '').trim().toUpperCase();
  const byKey = new Map(out.brands.map((x) => [key(x), x]));
  const assigned = new Set();
  out.brands.forEach((x) => x.ids.forEach((i) => assigned.add(i)));
  const un = new Set((b.unassigned || []).map(Number));
  for (const sb of BRANDS_SEED.brands) {
    const fresh = sb.ids.filter((i) => !assigned.has(i));
    if (!fresh.length) continue;
    let t = byKey.get(key(sb));
    if (!t) {
      t = { en: sb.en, ar: sb.ar, logo: '', hidden: false, ids: [] };
      out.brands.push(t);
      byKey.set(key(sb), t);
    }
    fresh.forEach((i) => { t.ids.push(i); assigned.add(i); un.delete(i); });
  }
  out.unassigned = [...un];
  // الماركات العالمية المعروفة أولًا، والباقي بنفس ترتيبه
  const pri = BRANDS_SEED.priority || [];
  const rank = (x) => { const k = pri.indexOf(key(x)); return k < 0 ? 9999 : k; };
  out.brands = out.brands.map((x, i) => [x, i]).sort((p, q) => rank(p[0]) - rank(q[0]) || p[1] - q[1]).map((p) => p[0]);
  return out;
}

function cleanBrands(b) {
  const seen = new Set();
  const ids = (list) => (Array.isArray(list) ? list : []).map(Number).filter((n) => Number.isFinite(n) && n > 0 && !seen.has(n) && seen.add(n));
  const brands = (Array.isArray(b.brands) ? b.brands : []).slice(0, 400).map((x) => ({
    en: str(x.en, 40), ar: str(x.ar, 40), logo: str(x.logo, 600), hidden: !!x.hidden, ids: ids(x.ids),
  })).filter((x) => x.en || x.ar);
  return { v: SEED_V, brands, unassigned: ids(b.unassigned), fixLogos2: true };
}

async function saveBrands(req, env) {
  const b = await req.json().catch(() => ({}));
  if (!(await pinOk(env, req.headers.get('x-pin')))) return json({ error: 'الرمز السري غير صحيح' }, 403);
  const c = cleanBrands(b);
  await env.CONFIG.put('brands', JSON.stringify(c));
  return json({ ok: true, brands: c });
}

/** أسماء المنتجات للمراجعة في اللوحة — تُقرأ من صفحة المنتج وتُحفظ. */
async function productNames(req, env) {
  const b = await req.json().catch(() => ({}));
  const ids = (Array.isArray(b.ids) ? b.ids : []).map(Number).filter((n) => n > 0).slice(0, 40);
  const out = {};
  const miss = [];
  await Promise.all(ids.map(async (id) => {
    const v = await env.CONFIG.get('pn:' + id);
    if (v) out[id] = JSON.parse(v); else miss.push(id);
  }));
  for (let i = 0; i < miss.length; i += 8) {
    await Promise.all(miss.slice(i, i + 8).map(async (id) => {
      try {
        const r = await fetch('https://' + STORE_HOST + '/ar/?product_id=' + id, { headers: { 'user-agent': 'Mozilla/5.0 (iPhone) BronzPanel' } });
        const html = await r.text();
        const pick = (p) => {
          const m = html.match(new RegExp('<meta[^>]+property=["\']' + p + '["\'][^>]*content=["\']([^"\']+)', 'i'));
          return m ? m[1].replace(/&amp;/g, '&').replace(/&quot;/g, '"').trim() : '';
        };
        let name = pick('og:title');
        if (!name) { const t = html.match(/<title>([^<]+)<\/title>/i); name = t ? t[1].trim() : ''; }
        name = name.replace(/\s*\|\s*.*$/, '').trim();
        const item = { name: name || ('منتج ' + id), image: pick('og:image') };
        out[id] = item;
        if (name) await env.CONFIG.put('pn:' + id, JSON.stringify(item), { expirationTtl: 60 * 60 * 24 * 30 });
      } catch {
        out[id] = { name: 'منتج ' + id, image: '' };
      }
    }));
  }
  return json({ names: out });
}

async function sha(text) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode('bronz:' + text));
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** أول رمز يُحفظ يصير هو رمز اللوحة. */
async function pinOk(env, pin) {
  pin = String(pin || '').trim();
  if (pin.length < 4) return false;
  const h = await sha(pin);
  const saved = await env.CONFIG.get('pin');
  if (!saved) {
    await env.CONFIG.put('pin', h);
    return true;
  }
  return saved === h;
}

const str = (v, max = 200) => String(v ?? '').trim().slice(0, max);
const num = (v) => {
  const n = Number(v);
  return Number.isFinite(n) && n > 0 ? n : undefined;
};

function cleanLink(l) {
  l = l || {};
  return { to: LINKS.includes(l.to) ? l.to : 'none', value: str(l.value, 500) };
}

function cleanBlock(b) {
  b = b || {};
  const hidden = !!b.hidden;
  switch (b.type) {
    case 'banners':
    case 'features':
    case 'installments':
      return { type: b.type, hidden };
    case 'hero':
      return {
        type: 'hero', hidden,
        slides: (Array.isArray(b.slides) ? b.slides : []).slice(0, 8).map((sl) => ({
          title: str(sl.title, 40), sub: str(sl.sub, 60), big: str(sl.big, 12),
          image: str(sl.image, 600), bg: /^#[0-9a-fA-F]{6}$/.test(str(sl.bg, 7)) ? str(sl.bg, 7) : '',
          link: cleanLink(sl.link),
        })),
      };
    case 'banner': {
      const image = str(b.image, 600);
      return image ? { type: 'banner', hidden, image, link: cleanLink(b.link) } : null;
    }
    case 'circles':
      return {
        type: 'circles', hidden,
        rows: [1, 2, 3].includes(Number(b.rows)) ? Number(b.rows) : 1,
        title: str(b.title, 40),
        items: (Array.isArray(b.items) ? b.items : []).slice(0, 40).map((it) => ({
          label: str(it.label, 30), image: str(it.image, 600), link: cleanLink(it.link),
        })),
      };
    case 'products': {
      const source = [...SPECIAL, 'category', 'custom'].includes(b.source) ? b.source : 'latest';
      const id = num(b.id);
      if (source === 'category' && !id) return null;
      // روابط منتجات مثبّتة (تطلع أول القائمة) — أو كل القائمة لو المصدر custom
      const links = (Array.isArray(b.links) ? b.links : []).map((l) => str(l, 500)).filter(Boolean).slice(0, 40);
      if (source === 'custom' && !links.length) return null;
      return {
        type: 'products', hidden, source, id, links,
        title: str(b.title, 40),
        style: b.style === 'grid' ? 'grid' : 'rail',
        limit: Math.min(40, Math.max(2, Math.round(Number(b.limit) || 10))),
      };
    }
  }
  return null;
}

function clean(c) {
  const blocks = (Array.isArray(c.blocks) ? c.blocks : []).slice(0, 40).map(cleanBlock).filter(Boolean);
  const p = c.popup || {};
  const popup = {
    active: !!p.active,
    id: str(p.id, 40) || String(Date.now()),
    image: str(p.image, 600),
    title: str(p.title, 60),
    body: str(p.body, 240),
    button: str(p.button, 30) || 'تسوّق الآن',
    open: ['none', 'offers', 'latest', 'best', 'product', 'category', 'url'].includes(p.open) ? p.open : 'none',
    value: str(p.value, 500),
    freq: ['once', 'daily', 'always'].includes(p.freq) ? p.freq : 'once',
  };
  // موعد نهاية العروض: تاريخ صالح أو فاضي (بدون عدّاد)
  const se = str(c.saleEnd, 40);
  const saleEnd = se && !Number.isNaN(Date.parse(se)) ? se : '';
  // أقل نسخة مسموحة للتطبيق (مثل 1.0.9) — فاضي = بدون تحديث إجباري
  const mv = str(c.minVersion, 20);
  const minVersion = /^\d+(\.\d+){0,3}$/.test(mv) ? mv : '';
  return { v: Date.now(), blocks, popup, saleEnd, minVersion, samples1: true, samples2: true, samples3: true, banners1: true, order2: true, order3: true, order4: true, order5: true, order6: true, order7: true, order8: true };
}

// ───────── الروابط المختصرة ─────────

const HAS_ID = /\/[pc]\d+(?:$|[\/?#])|\/category\//;

/** يحوّل رابط سلة المختصر (مثل bronz-sa.com/ar/gZoZmEO) إلى الرابط الكامل اللي فيه رقم المنتج. */
async function resolveLink(v) {
  try {
    const u = new URL(String(v || '').trim());
    if (!u.hostname.endsWith(STORE_HOST) || HAS_ID.test(u.pathname)) return v;
    const r = await fetch(u.toString(), { redirect: 'follow', headers: { 'user-agent': 'Mozilla/5.0 (iPhone) BronzPanel' } });
    if (HAS_ID.test(new URL(r.url).pathname)) return r.url;
    const html = await r.text();
    const m = html.match(/<link[^>]+rel=["']canonical["'][^>]*href=["']([^"']+)/i)
      || html.match(/<meta[^>]+property=["']og:url["'][^>]*content=["']([^"']+)/i);
    const full = m ? m[1].replace(/&amp;/g, '&') : '';
    return full && HAS_ID.test(new URL(full, u).pathname) ? new URL(full, u).toString() : v;
  } catch {
    return v;
  }
}

/** يحلّ كل الروابط المختصرة في الإعدادات قبل الحفظ (البوب اب + الأيقونات). */
async function resolveLinks(c) {
  const jobs = [];
  if (['product', 'url'].includes(c.popup.open) && c.popup.value) {
    jobs.push(resolveLink(c.popup.value).then((v) => { c.popup.value = v; }));
  }
  for (const b of c.blocks) {
    if (b.type === 'hero') {
      for (const sl of b.slides) {
        if (['product', 'url'].includes(sl.link.to) && sl.link.value) {
          jobs.push(resolveLink(sl.link.value).then((v) => { sl.link.value = v; }));
        }
      }
    }
    if (b.type === 'banner' && ['product', 'url'].includes(b.link.to) && b.link.value) {
      jobs.push(resolveLink(b.link.value).then((v) => { b.link.value = v; }));
    }
    if (b.type !== 'circles') continue;
    for (const it of b.items) {
      if (['product', 'url'].includes(it.link.to) && it.link.value) {
        jobs.push(resolveLink(it.link.value).then((v) => { it.link.value = v; }));
      }
    }
  }
  await Promise.all(jobs);
}

async function saveConfig(req, env) {
  const b = await req.json().catch(() => ({}));
  if (!(await pinOk(env, req.headers.get('x-pin')))) return json({ error: 'الرمز السري غير صحيح' }, 403);
  const c = clean(b);
  await resolveLinks(c);
  await env.CONFIG.put('config', JSON.stringify(c));
  return json({ ok: true, config: c });
}

// ───────── الصور ─────────

async function upload(req, env, url) {
  if (!(await pinOk(env, req.headers.get('x-pin')))) return json({ error: 'الرمز السري غير صحيح' }, 403);
  const type = (req.headers.get('content-type') || 'image/jpeg').split(';')[0];
  if (!/^image\/(jpeg|png|webp|gif)$/.test(type)) return json({ error: 'نوع الصورة غير مدعوم' }, 400);
  const buf = await req.arrayBuffer();
  if (buf.byteLength > 3 * 1024 * 1024) return json({ error: 'الصورة كبيرة (أقصى 3MB)' }, 400);
  const id = crypto.randomUUID().replace(/-/g, '').slice(0, 16) + '.' + type.split('/')[1].replace('jpeg', 'jpg');
  await env.CONFIG.put('img:' + id, buf, { metadata: { type } });
  return json({ url: url.origin + '/m/' + id });
}

async function media(env, url) {
  const id = url.pathname.slice(3);
  const { value, metadata } = await env.CONFIG.getWithMetadata('img:' + id, { type: 'arrayBuffer' });
  if (!value) return new Response('not found', { status: 404 });
  return new Response(value, {
    headers: {
      'content-type': (metadata && metadata.type) || 'image/jpeg',
      'cache-control': 'public, max-age=31536000, immutable',
      'access-control-allow-origin': '*',
    },
  });
}

// ───────── صورة منتج من رابطه في المتجر ─────────

async function ogImage(url) {
  let target;
  try {
    target = new URL(url.searchParams.get('url') || '');
  } catch {
    return json({ error: 'رابط غير صالح' }, 400);
  }
  if (!target.hostname.endsWith(STORE_HOST)) return json({ error: 'الرابط لازم يكون من متجر برونز' }, 400);
  const r = await fetch(target.toString(), { headers: { 'user-agent': 'Mozilla/5.0 (iPhone) BronzPanel' } });
  const html = await r.text();
  const meta = (p) => {
    const a = html.match(new RegExp('<meta[^>]+(?:property|name)=["\']' + p + '["\'][^>]*content=["\']([^"\']+)', 'i'));
    const b = html.match(new RegExp('<meta[^>]+content=["\']([^"\']+)["\'][^>]*(?:property|name)=["\']' + p + '["\']', 'i'));
    const m = a || b;
    return m ? m[1].replace(/&amp;/g, '&') : '';
  };
  return json({ image: meta('og:image'), title: meta('og:title') });
}

// ───────── التسويق بالعمولة ─────────
// العميل يطلب من التطبيق ← يظهر في اللوحة ← نعتمده بكود الكوبون ورابط لوحة المسوّق من سلة ← يوصله إشعار

const affKey = (cid) => 'aff:' + cid;
async function affIndex(env) {
  try { return JSON.parse((await env.CONFIG.get('aff:index')) || '[]'); } catch { return []; }
}

async function affRequest(req, env) {
  const b = await req.json().catch(() => ({}));
  const cid = str(b.cid, 20).replace(/\D/g, '');
  if (!cid) return json({ error: 'سجّل دخولك أول' }, 400);
  const old = JSON.parse((await env.CONFIG.get(affKey(cid))) || 'null');
  if (old && (old.status === 'pending' || old.status === 'ready')) return json(affPublic(old));
  const rec = { cid, name: str(b.name, 60), phone: str(b.phone, 20), status: 'pending', at: Date.now() };
  await env.CONFIG.put(affKey(cid), JSON.stringify(rec));
  const idx = (await affIndex(env)).filter((x) => x !== cid);
  idx.unshift(cid);
  await env.CONFIG.put('aff:index', JSON.stringify(idx.slice(0, 500)));
  return json(affPublic(rec));
}

function affPublic(r) {
  if (!r) return { status: 'none' };
  return r.status === 'ready' ? { status: 'ready', code: r.code, link: r.link } : { status: r.status };
}

async function affStatus(env, url) {
  const cid = (url.searchParams.get('cid') || '').replace(/\D/g, '');
  if (!cid) return json({ status: 'none' });
  const r = JSON.parse((await env.CONFIG.get(affKey(cid))) || 'null');
  return json(affPublic(r), 200, { 'cache-control': 'no-store' });
}

async function affList(req, env) {
  if (!(await pinOk(env, req.headers.get('x-pin')))) return json({ error: 'الرمز السري غير صحيح' }, 403);
  const idx = await affIndex(env);
  const out = [];
  for (const cid of idx.slice(0, 200)) {
    const r = JSON.parse((await env.CONFIG.get(affKey(cid))) || 'null');
    if (r) out.push(r);
  }
  return json({ items: out }, 200, { 'cache-control': 'no-store' });
}

async function affDecide(req, env) {
  if (!(await pinOk(env, req.headers.get('x-pin')))) return json({ error: 'الرمز السري غير صحيح' }, 403);
  const b = await req.json().catch(() => ({}));
  const cid = str(b.cid, 20).replace(/\D/g, '');
  const r = JSON.parse((await env.CONFIG.get(affKey(cid))) || 'null');
  if (!r) return json({ error: 'الطلب غير موجود' }, 404);
  let push;
  if (b.action === 'approve') {
    const code = str(b.code, 40).trim();
    let link = str(b.link, 500).trim();
    if (!code) return json({ error: 'اكتب كود الكوبون' }, 400);
    if (link && !/^https?:\/\//.test(link)) link = 'https://' + link;
    Object.assign(r, { status: 'ready', code, link, doneAt: Date.now() });
    push = { title: 'كوبونك جاهز 🎉', body: 'كوبون التسويق ' + code + ' صار جاهز. شاركه واربح من كل طلب 💰' };
  } else if (b.action === 'reject') {
    Object.assign(r, { status: 'rejected', doneAt: Date.now() });
    push = { title: 'طلب التسويق بالعمولة', body: 'ما تمت الموافقة على طلبك حاليًا، تقدر تطلب مرة ثانية لاحقًا' };
  } else if (b.action === 'reset') {
    Object.assign(r, { status: 'pending', code: '', link: '' });
  } else return json({ error: 'إجراء غير معروف' }, 400);
  await env.CONFIG.put(affKey(cid), JSON.stringify(r));
  let sent = 0;
  if (push) {
    const key = await osKey(env);
    if (key) {
      try {
        const res = await osSend(key, {
          app_id: APP_ID, target_channel: 'push',
          headings: { en: push.title, ar: push.title }, contents: { en: push.body, ar: push.body },
          include_aliases: { external_id: [cid] }, data: { affiliate: '1' },
        });
        sent = (res && res.out && res.out.recipients) || 0;
      } catch {}
    }
  }
  return json({ ok: true, item: r, sent });
}

// ───────── الإشعارات ─────────

async function send(req, env) {
  const key = (req.headers.get('x-key') || '').trim().replace(/^Key\s+/i, '');
  if (!key) return json({ error: 'المفتاح مفقود' }, 401);

  const b = await req.json();
  const title = str(b.title, 60) || 'برونز';
  const body = str(b.body, 240);
  if (!body) return json({ error: 'اكتب نص الإشعار' }, 400);

  const msg = {
    app_id: APP_ID,
    target_channel: 'push',
    headings: { en: title, ar: title },
    contents: { en: body, ar: body },
  };
  const customer = str(b.customer, 40);
  const phone = normPhone(b.phone);
  if (phone) msg.filters = [{ field: 'tag', key: 'phone', relation: '=', value: phone }];
  else if (customer) msg.include_aliases = { external_id: [customer] };
  else msg.included_segments = ['Total Subscriptions'];

  const v = str(b.value, 500);
  const data = {};
  if (b.open === 'order' && v) data.order_id = v;
  // رابط منتج/قسم بدون رقم (رابط مختصر) يُرسل كرابط والتطبيق يحوّله بنفسه
  if (b.open === 'product' && v) {
    const id = (v.match(/\/p(\d+)/) || [])[1];
    if (id) data.product_id = id; else if (/^https?:/.test(v)) data.url = v; else data.product_id = v;
  }
  if (b.open === 'category' && v) {
    const id = (v.match(/\/c(\d+)/) || [])[1];
    if (id) data.category_id = id; else if (/^https?:/.test(v)) data.url = v; else data.category_id = v;
  }
  if (b.open === 'url' && v) data.url = v;
  if (b.open === 'offers') data.offers = '1';
  if (b.open === 'wallet') data.wallet = '1';
  if (Object.keys(data).length) msg.data = data;

  const res = await sendToned(key, msg);
  // المفتاح شغّال؟ نحفظه للتذكيرات التلقائية
  if (res.status < 300 && env) await env.CONFIG.put('os_key', key);
  return json(res.out, res.status);
}

/** جوال سعودي → آخر 9 أرقام (5xxxxxxxx) أو '' */
function normPhone(v) {
  const d = String(v || '').replace(/\D/g, '');
  return d.length >= 9 ? d.slice(-9) : '';
}

// ───────── نغمة الإشعارات ─────────
// كل عميل يختار من التطبيق: «نغمة برونز» (الافتراضي) أو نغمة جواله — محفوظة كوسم tone.
// الإرسال الجماعي/بالفلاتر يتقسم لدفعتين: وحدة بنغمة برونز ووحدة بالنغمة الافتراضية.
const TONE_FILE = 'bronz_tone.wav';
async function sendToned(key, msg) {
  // كل الإشعارات بنغمة برونز (الأجهزة اللي ما عندها الملف تشغّل النغمة العادية تلقائيًا)
  const r = await fetch('https://api.onesignal.com/notifications?c=push', {
    method: 'POST',
    headers: { Authorization: 'Key ' + key, 'Content-Type': 'application/json' },
    body: JSON.stringify({ app_id: APP_ID, target_channel: 'push', ...msg, ios_sound: TONE_FILE }),
  });
  return { status: r.status, out: await r.json().catch(() => ({})) };
}

function json(o, s = 200, extra = {}) {
  return new Response(JSON.stringify(o), {
    status: s,
    headers: { 'content-type': 'application/json; charset=utf-8', ...CORS, ...extra },
  });
}


// ───────── التذكيرات التلقائية ─────────

const STORE_ID = '320693818';

async function osKey(env) {
  return (await env.CONFIG.get('os_key')) || '';
}

/** يحفظ مفتاح OneSignal (من اللوحة) بعد التأكد إنه صحيح. */
async function saveKey(req, env) {
  const b = await req.json().catch(() => ({}));
  const key = String(b.key || '').trim().replace(/^Key\s+/i, '');
  if (!key) return json({ error: 'المفتاح مفقود' }, 400);
  if ((await osKey(env)) === key) return json({ ok: true });
  const r = await fetch('https://api.onesignal.com/notifications?app_id=' + APP_ID + '&limit=1', {
    headers: { Authorization: 'Key ' + key },
  });
  if (!r.ok) return json({ error: 'المفتاح غير صحيح' }, 401);
  await env.CONFIG.put('os_key', key);
  return json({ ok: true });
}

async function osSend(key, msg) {
  return sendToned(key, msg);
}

/** السلال المتروكة: كل عميل غيّر سلته قبل 1–2 ساعة وما طلب، يوصله تذكير واحد.
 *  ما نرسل بين 1 الفجر و8 الصبح (بتوقيت الرياض) — أول دفعة الساعة 9 تغطي الليل. */
async function cartReminders(env, when) {
  const key = await osKey(env);
  if (!key) return;
  const h = (new Date(when || Date.now()).getUTCHours() + 3) % 24;
  if (h >= 1 && h <= 8) return;
  const upTo = h === 9 ? 10 * 3600 : 2 * 3600;
  const res = await osSend(key, {
    filters: [
      { field: 'tag', key: 'cart_at', relation: 'time_elapsed_gt', value: '3600' },
      { field: 'tag', key: 'cart_at', relation: 'time_elapsed_lt', value: String(upTo) },
      { field: 'tag', key: 'cart_n', relation: '>', value: '0' },
    ],
    headings: { en: 'سلتك تنتظرك 🛍️', ar: 'سلتك تنتظرك 🛍️' },
    contents: {
      en: "{{ cart_item | default: 'منتجاتك' }} لسا في السلة — كمّل طلبك قبل ما تخلص الكمية",
      ar: "{{ cart_item | default: 'منتجاتك' }} لسا في السلة — كمّل طلبك قبل ما تخلص الكمية",
    },
    data: { cart: '1' },
  });
  await env.CONFIG.put('auto:cart', JSON.stringify({ at: Date.now(), status: res.status, recipients: res.out.recipients ?? null }));
}

/** العميل يطلب التنبيه عند توفّر منتج. */
async function watch(req, env) {
  const b = await req.json().catch(() => ({}));
  const id = String(b.id || '').replace(/\D/g, '');
  const sub = String(b.sub || '').trim();
  if (!id || !/^[0-9a-f-]{20,64}$/i.test(sub)) return json({ error: 'بيانات ناقصة' }, 400);
  const w = await loadWatch(env);
  const ids = Object.keys(w);
  if (!w[id] && ids.length >= 500) return json({ error: 'القائمة ممتلئة' }, 429);
  const e = w[id] || { name: '', subs: [], at: Date.now() };
  e.name = str(b.name, 80) || e.name;
  if (!e.subs.includes(sub)) e.subs.push(sub);
  if (e.subs.length > 5000) e.subs = e.subs.slice(-5000);
  e.at = Date.now();
  w[id] = e;
  await env.CONFIG.put('watch', JSON.stringify(w));
  return json({ ok: true });
}

async function loadWatch(env) {
  try { return JSON.parse((await env.CONFIG.get('watch')) || '{}') || {}; } catch { return {}; }
}

/** هل المنتج متوفّر الحين؟ (من واجهة متجر سلة) — null لو ما قدرنا نعرف. */
async function isAvailable(id) {
  try {
    const r = await fetch('https://api.salla.dev/store/v1/products/' + id + '/details', {
      headers: { 'Store-Identifier': STORE_ID, 'Accept-Language': 'ar', accept: 'application/json' },
    });
    if (!r.ok) return null;
    const d = ((await r.json()) || {}).data || {};
    if (typeof d.is_available === 'boolean') return d.is_available;
    if (d.status) return d.status === 'sale';
    return null;
  } catch {
    return null;
  }
}

async function stockCheck(env) {
  const w = await loadWatch(env);
  const ids = Object.keys(w);
  if (!ids.length) return;
  const key = await osKey(env);
  const now = Date.now();
  let changed = false;
  const log = [];
  for (const id of ids) {
    const e = w[id];
    if (now - (e.at || 0) > 60 * 864e5) { delete w[id]; changed = true; continue; } // أقدم من شهرين
    if (!key) continue;
    if ((await isAvailable(id)) !== true) continue;
    const name = e.name || 'المنتج';
    for (let i = 0; i < e.subs.length; i += 2000) {
      await osSend(key, {
        include_subscription_ids: e.subs.slice(i, i + 2000),
        headings: { en: 'رجع متوفّر 🎉', ar: 'رجع متوفّر 🎉' },
        contents: { en: name + ' صار متوفّر الحين — الحق عليه قبل ما يخلص', ar: name + ' صار متوفّر الحين — الحق عليه قبل ما يخلص' },
        data: { product_id: id },
      });
    }
    log.push({ id, name, n: e.subs.length });
    delete w[id];
    changed = true;
  }
  if (changed) await env.CONFIG.put('watch', JSON.stringify(w));
  if (log.length) await env.CONFIG.put('auto:stock', JSON.stringify({ at: now, sent: log }));
}

// ───────── إشعار تغيّر حالة الطلب ─────────
// التطبيق يسجّل العميل اللي عنده طلب جاري (رمز دخوله للمتجر + جواله)، واللوحة تفحص طلباته
// كل 5 دقائق وترسل له كل تغيير. الرمز ينحذف أول ما تخلص طلباته أو يسجّل خروج أو ينتهي.

const OW = 'ow:';
const OW_BATCH = 40; // حد الطلبات الخارجية لكل تشغيل
const OW_TTL = 60 * 86400;
const FINAL = ['delivered', 'canceled', 'cancelled', 'restored', 'deleted', 'refunded'];

function jwt(token) {
  try {
    const p = token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/');
    return JSON.parse(atob(p + '='.repeat((4 - (p.length % 4)) % 4))) || {};
  } catch {
    return {};
  }
}

const owKey = async (token) => {
  const c = jwt(token);
  return c.sub ? OW + (await sha('ow:' + c.sub)).slice(0, 40) : '';
};

/** طلبات العميل الأخيرة: { status, orders } — orders = null لو ما قدرنا نقراها. */
async function customerOrders(token) {
  try {
    const r = await fetch('https://api.salla.dev/store/v1/orders', {
      headers: { Authorization: 'Bearer ' + token, 'Store-Identifier': STORE_ID, 'Accept-Language': 'ar', accept: 'application/json' },
    });
    if (!r.ok) return { status: r.status, orders: null };
    const b = (await r.json()) || {};
    const list = Array.isArray(b.data) ? b.data : (b.data && Array.isArray(b.data.data) ? b.data.data : null);
    if (!list) return { status: r.status, orders: null };
    return {
      status: r.status,
      orders: list.slice(0, 15).map((o) => {
        const st = o.status && typeof o.status === 'object' ? o.status : {};
        const d = o.created_at || (o.date && typeof o.date === 'object' ? o.date.date : o.date) || '';
        const at = typeof d === 'number' ? d * 1000 : Date.parse(String(d).slice(0, 10));
        return {
          id: String(o.id || ''),
          number: String(o.reference_id || o.id || ''),
          name: String((st.customized && st.customized.name) || st.name || '').trim(),
          slug: String(st.slug || '').toLowerCase(),
          at: Number.isFinite(at) ? at : Date.now(),
        };
      }).filter((o) => o.id && o.name),
    };
  } catch {
    return { status: 0, orders: null };
  }
}

/** طلب لسا جاري (وعمره أقل من 60 يوم). */
const isOpen = (o) => !FINAL.includes(o.slug) && Date.now() - o.at < OW_TTL * 1000;
const seenOf = (orders) => Object.fromEntries(orders.map((o) => [o.id, o.slug + '|' + o.name]));

async function owGet(env, k) {
  try { return JSON.parse((await env.CONFIG.get(k)) || 'null'); } catch { return null; }
}

async function orderWatch(req, env) {
  const b = await req.json().catch(() => ({}));
  const token = String(b.token || '').trim();
  const sub = String(b.sub || '').trim();
  if (token.length > 4000 || !/^[0-9a-f-]{20,64}$/i.test(sub)) return json({ error: 'بيانات ناقصة' }, 400);
  const k = await owKey(token);
  if (!k) return json({ error: 'بيانات ناقصة' }, 400);
  const r = await customerOrders(token); // سلة تتأكد من الرمز
  if (!r.orders) {
    await env.CONFIG.put('auto:orders_err', JSON.stringify({ at: Date.now(), status: r.status }));
    return json({ error: 'تعذّر قراءة الطلبات', status: r.status }, 502);
  }
  if (!r.orders.some(isOpen)) {
    await env.CONFIG.delete(k);
    return json({ ok: true, open: 0 });
  }
  const old = await owGet(env, k);
  const subs = [...new Set([...((old && old.subs) || []), sub])].slice(-5);
  await env.CONFIG.put(k, JSON.stringify({ token, subs, seen: seenOf(r.orders) }), { expirationTtl: OW_TTL });
  return json({ ok: true, open: r.orders.filter(isOpen).length });
}

async function orderUnwatch(req, env) {
  const b = await req.json().catch(() => ({}));
  const k = await owKey(String(b.token || ''));
  const sub = String(b.sub || '');
  const e = k ? await owGet(env, k) : null;
  // لازم يكون الجوال نفسه مسجّل عندنا
  if (e && e.subs.includes(sub)) {
    e.subs = e.subs.filter((x) => x !== sub);
    if (e.subs.length) await env.CONFIG.put(k, JSON.stringify(e), { expirationTtl: OW_TTL });
    else await env.CONFIG.delete(k);
  }
  return json({ ok: true });
}

async function orderCheck(env, when) {
  const key = await osKey(env);
  if (!key) return;
  const keys = [];
  let cursor;
  do {
    const l = await env.CONFIG.list({ prefix: OW, cursor });
    keys.push(...l.keys.map((x) => x.name));
    cursor = l.list_complete ? null : l.cursor;
  } while (cursor);
  if (!keys.length) return;
  // لو العملاء أكثر من حد التشغيل الواحد نفحصهم على دفعات بالدور
  const batches = Math.ceil(keys.length / OW_BATCH);
  const n = Math.floor((when || Date.now()) / 300000) % batches;
  const sent = [];
  for (const k of keys.slice(n * OW_BATCH, (n + 1) * OW_BATCH)) {
    try {
      const e = await owGet(env, k);
      if (!e) continue;
      const r = await customerOrders(e.token);
      if (r.status === 401 || r.status === 403) { await env.CONFIG.delete(k); continue; } // انتهى الدخول
      if (!r.orders) continue;
      const now = seenOf(r.orders);
      const changed = r.orders.filter((o) => e.seen[o.id] && e.seen[o.id] !== now[o.id]);
      const added = r.orders.some((o) => !e.seen[o.id]);
      if (!changed.length && !added) {
        if (!r.orders.some(isOpen)) await env.CONFIG.delete(k);
        continue;
      }
      // نحفظ قبل الإرسال حتى ما يتكرر الإشعار
      if (r.orders.some(isOpen)) {
        await env.CONFIG.put(k, JSON.stringify({ ...e, seen: now }), { expirationTtl: OW_TTL });
      } else {
        await env.CONFIG.delete(k);
      }
      for (const o of changed.slice(0, 3)) {
        const text = 'طلبك رقم ' + o.number + ' صار: ' + o.name;
        const res = await osSend(key, {
          include_subscription_ids: e.subs,
          headings: { en: 'تحديث على طلبك', ar: 'تحديث على طلبك' },
          contents: { en: text, ar: text },
          data: { order_id: o.id, order_number: o.number },
        });
        sent.push(res.status);
      }
    } catch { /* عميل واحد ما يوقف الباقين */ }
  }
  if (sent.length) await env.CONFIG.put('auto:orders', JSON.stringify({ at: Date.now(), sent: sent.length, status: sent[0] }));
}

/** حالة التذكيرات التلقائية للوحة. */
async function autoStatus(env) {
  const w = await loadWatch(env);
  const parse = async (k) => { try { return JSON.parse((await env.CONFIG.get(k)) || 'null'); } catch { return null; } };
  return json({
    key: !!(await osKey(env)),
    watching: Object.entries(w).map(([id, e]) => ({ id, name: e.name, n: e.subs.length })),
    cart: await parse('auto:cart'),
    stock: await parse('auto:stock'),
    orders: await parse('auto:orders'),
    ordersWatching: (await env.CONFIG.list({ prefix: OW })).keys.length,
    ordersError: await parse('auto:orders_err'),
  }, 200, { 'cache-control': 'no-store' });
}
