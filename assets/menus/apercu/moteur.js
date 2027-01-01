// Fait tourner les vrais scripts des menus (Luau en WebAssembly) et dessine leur interface sur un canvas.
export function paquet(fichiers) {
  // chaque ModuleScript devient une fonction ; `export type` n'a de sens qu'en tête de fichier
  return Object.entries(fichiers).map(([chemin, source]) => [chemin,
    `MODULES[${JSON.stringify(chemin)}] = function(script)\n${source.replace(/^export type/gm, 'type')}\nend`]);
}

export async function creer({ LuauState, mock, fichiers, canvas, atlas, fond, barre = 0, erreur = console.error }) {
  let image, lancer, commande, pixels;
  const s = await LuauState.createAsync({
    js_erreur: erreur,
    js_pret: (a, b, c, d) => { image = a; lancer = b; commande = c; pixels = d; },
  });
  await s.loadstring(mock, 'roblox', true)();
  for (const [nom, code] of paquet(fichiers)) await s.loadstring(code, nom, true)();
  await lancer(canvas.width, canvas.height, barre);
  const ctx = canvas.getContext('2d');
  const teintes = new Map();
  const teinter = (a, x, y, l, h, c) => {
    c &= 0xf8f8f8;                     // peu de nuances, pour garder les images en mémoire
    const cle = `${a} ${x} ${y} ${c}`;
    let t = teintes.get(cle);
    if (!t) {
      if (teintes.size > 700) teintes.clear();
      t = document.createElement('canvas'); t.width = l; t.height = h;
      const k = t.getContext('2d');
      k.drawImage(atlas[a - 1], x, y, l, h, 0, 0, l, h);
      k.globalCompositeOperation = 'multiply'; k.fillStyle = '#' + c.toString(16).padStart(6, '0'); k.fillRect(0, 0, l, h);
      k.globalCompositeOperation = 'destination-in'; k.drawImage(atlas[a - 1], x, y, l, h, 0, 0, l, h);
      teintes.set(cle, t);
    }
    return t;
  };
  let nuit = 0;
  const evts = [];
  const infos = { nb: 0, clicable: false };
  const hexa = c => '#' + c.toString(16).padStart(6, '0');

  async function avancer(dt) {
    let r = image(dt, evts.splice(0).join('\n'));
    if (r instanceof Promise) r = await r;
    if (Array.isArray(r)) r = r[0];
    const [tete, corps, mots] = r.split('\x02');
    const T = tete.split(' ');
    infos.nb = +T[0]; infos.clicable = T[2] === '1';
    nuit += ((+T[1]) - nuit) * Math.min(1, dt * 1.5);
    const o = corps === '' ? [] : corps.split(' '), txt = mots.split('\x01');
    const W = canvas.width, H = canvas.height;
    ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.imageSmoothingEnabled = true;
    if (fond) {
      const k = Math.max(W / fond.width, H / fond.height), l = fond.width * k, h = fond.height * k;
      ctx.drawImage(fond, (W - l) / 2, (H - h) * .42, l, h);
      if (nuit > .01) { ctx.globalAlpha = nuit * .62; ctx.fillStyle = '#120a3c'; ctx.fillRect(0, 0, W, H); }
    } else { ctx.fillStyle = '#3a2870'; ctx.fillRect(0, 0, W, H); }
    ctx.imageSmoothingEnabled = false; ctx.textBaseline = 'alphabetic';
    ctx.save();
    const R = Math.round;
    for (let i = 0; i < o.length;) {
      const g = +o[i];
      if (g === 0) {
        ctx.restore(); ctx.save(); ctx.beginPath();
        const x = R(+o[i + 1]), y = R(+o[i + 2]);
        ctx.rect(x, y, R(+o[i + 1] + +o[i + 3]) - x, R(+o[i + 2] + +o[i + 4]) - y); ctx.clip(); i += 5; continue;
      }
      const cx = +o[i + 1], cy = +o[i + 2], l = +o[i + 3], h = +o[i + 4], rot = +o[i + 5], c = +o[i + 6];
      ctx.globalAlpha = +o[i + 7];
      let x = R(cx - l / 2), y = R(cy - h / 2), L = R(cx + l / 2) - x, Hh = R(cy + h / 2) - y;
      if (rot) { ctx.save(); ctx.translate(cx, cy); ctx.rotate(rot * Math.PI / 180); x = -l / 2; y = -h / 2; L = l; Hh = h; }
      if (g === 1) { ctx.fillStyle = hexa(c); ctx.fillRect(x, y, L, Hh); i += 8; }
      else if (g === 2) {
        const a = +o[i + 8], ix = +o[i + 9], iy = +o[i + 10], il = +o[i + 11], ih = +o[i + 12];
        if (c === 0xffffff) ctx.drawImage(atlas[a - 1], ix, iy, il, ih, x, y, L, Hh);
        else ctx.drawImage(teinter(a, ix, iy, il, ih, c), 0, 0, il, ih, x, y, L, Hh);
        i += 13;
      } else {
        // ici h est la taille du texte ; la police tient dans un carré, base à 7/8
        let t = txt[+o[i + 8]]; const al = +o[i + 9], max = +o[i + 10];
        const total = [...t].length * h;
        if (max >= 0) t = [...t].slice(0, max).join('');
        ctx.font = `${h}px "Press Start 2P"`; ctx.fillStyle = hexa(c);
        const gx = (rot ? -l / 2 : cx - l / 2) + (al === 0 ? 0 : al === 1 ? (l - total) / 2 : l - total);
        ctx.fillText(t, R(gx), R((rot ? 0 : cy) - h / 2 + h));
        i += 11;
      }
      if (rot) ctx.restore();
    }
    ctx.restore();
  }
  return { avancer, evenement: e => evts.push(e), commande: async c => { await commande(c); }, pixels: async n => { let r = pixels(n); r = await r; return Array.isArray(r) ? r[0] : r; }, infos };
}
