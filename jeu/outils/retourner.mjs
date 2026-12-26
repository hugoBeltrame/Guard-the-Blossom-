// Corrige sur place des GLB déjà fabriqués (avant le demi-tour de paquet.py et assembler.py), sans rien retélécharger.
//   node retourner.mjs DOSSIER_SOURCE DOSSIER_SORTIE
// - map_*.glb et modeles_*.glb : demi-tour autour de Y, texture émissive retirée
// - images.glb : les lueurs retirées ci-dessus, plus Ciel_*.png et Menus_*.png, chacune sur un plan « Image__nom »
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const [source, sortie] = process.argv.slice(2);
mkdirSync(sortie, { recursive: true });

function lire(chemin) {
	const b = readFileSync(chemin);
	const n = b.readUInt32LE(12);
	return { j: JSON.parse(b.subarray(20, 20 + n)), d: Buffer.from(b.subarray(28 + n)) };
}

function ecrire(chemin, j, d) {
	d = Buffer.concat([d, Buffer.alloc((4 - (d.length % 4)) % 4)]);
	j.buffers = [{ byteLength: d.length }];
	let t = Buffer.from(JSON.stringify(j));
	t = Buffer.concat([t, Buffer.alloc((4 - (t.length % 4)) % 4, " ")]);
	const e = Buffer.alloc(20), f = Buffer.alloc(8);
	e.write("glTF"), e.writeUInt32LE(2, 4), e.writeUInt32LE(28 + t.length + d.length, 8), e.writeUInt32LE(t.length, 12), e.write("JSON", 16);
	f.writeUInt32LE(d.length, 0), f.write("BIN\0", 4);
	writeFileSync(chemin, Buffer.concat([e, t, f, d]));
	console.log(chemin, ((28 + t.length + d.length) / 1e6).toFixed(2), "Mo");
}

const images = new Map();

function retourner(nom) {
	const { j, d } = lire(join(source, nom));
	const debut = (a) => (j.bufferViews[a.bufferView].byteOffset ?? 0) + (a.byteOffset ?? 0);
	const oppose = (o) => d.writeFloatLE(-d.readFloatLE(o), o);
	const faits = new Set();
	for (const m of j.meshes) for (const p of m.primitives) for (const k of ["POSITION", "NORMAL"]) {
		const i = p.attributes[k], a = j.accessors[i];
		if (faits.has(i)) continue;
		faits.add(i);
		for (let v = 0, o = debut(a); v < a.count; v++, o += 12) oppose(o), oppose(o + 8);
		if (a.min) {
			const [x0, y0, z0] = a.min, [x1, y1, z1] = a.max;
			a.min = [-x1, y0, -z1], a.max = [-x0, y1, -z0];
		}
	}
	for (const s of j.skins ?? []) {
		const a = j.accessors[s.inverseBindMatrices];
		for (let m = 0, o = debut(a); m < a.count; m++, o += 64) oppose(o + 48), oppose(o + 56);
		for (const n of s.joints) {
			const t = j.nodes[n].translation;
			if (t) t[0] = -t[0], t[2] = -t[2];
		}
	}
	for (const m of j.materials ?? []) {
		if (m.emissiveTexture) {
			const im = j.images[j.textures[m.emissiveTexture.index].source], v = j.bufferViews[im.bufferView];
			images.set(im.name, Buffer.from(d.subarray(v.byteOffset ?? 0, (v.byteOffset ?? 0) + v.byteLength)));
			delete m.emissiveTexture, delete m.emissiveFactor;
		}
	}
	// les images émissives ne servent plus : on les remplace par la couleur du modèle, déjà présente
	const servies = new Set((j.materials ?? []).flatMap((m) => Object.values(m.pbrMetallicRoughness ?? {}).concat(m.normalTexture ?? []).map((t) => t?.index)).filter((x) => x !== undefined));
	const rang = new Map(), textures = [];
	for (const i of [...servies].sort((a, b) => a - b)) rang.set(i, textures.push(j.textures[i]) - 1);
	const rangIm = new Map(), ims = [];
	for (const t of textures) {
		if (!rangIm.has(t.source)) rangIm.set(t.source, ims.push(j.images[t.source]) - 1);
		t.source = rangIm.get(t.source);
	}
	for (const m of j.materials ?? []) for (const t of [...Object.values(m.pbrMetallicRoughness ?? {}), m.normalTexture]) if (t?.index !== undefined) t.index = rang.get(t.index);
	if (textures.length) j.textures = textures, j.images = ims;
	ecrire(join(sortie, nom), j, d);
}

function planches() {
	const j = { asset: { version: "2.0" }, scene: 0, scenes: [{ nodes: [] }], nodes: [], meshes: [], accessors: [], bufferViews: [], materials: [], textures: [], images: [], samplers: [{}] };
	const bouts = [];
	let long = 0;
	const vue = (b) => {
		const vide = Buffer.alloc((4 - (long % 4)) % 4);
		bouts.push(vide, b);
		j.bufferViews.push({ buffer: 0, byteOffset: long + vide.length, byteLength: b.length });
		long += vide.length + b.length;
		return j.bufferViews.length - 1;
	};
	const flottants = (t, type, n, plus) => j.accessors.push({ bufferView: vue(Buffer.from(new Float32Array(t).buffer)), componentType: 5126, count: n, type, ...plus }) - 1;
	const pos = flottants([0, 0, 0, 4, 0, 0, 4, 4, 0, 0, 4, 0], "VEC3", 4, { min: [0, 0, 0], max: [4, 4, 0] });
	const nor = flottants([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1], "VEC3", 4), uv = flottants([0, 1, 1, 1, 1, 0, 0, 0], "VEC2", 4);
	const tri = j.accessors.push({ bufferView: vue(Buffer.from(new Uint16Array([0, 1, 2, 0, 2, 3]).buffer)), componentType: 5123, count: 6, type: "SCALAR" }) - 1;
	let i = 0;
	for (const [cle, png] of images) {
		const name = "Image__" + cle;
		j.images.push({ bufferView: vue(png), mimeType: "image/png", name });
		j.textures.push({ source: i, sampler: 0 });
		j.materials.push({ name, pbrMetallicRoughness: { baseColorTexture: { index: i }, metallicFactor: 0 } });
		j.meshes.push({ name, primitives: [{ attributes: { POSITION: pos, NORMAL: nor, TEXCOORD_0: uv }, indices: tri, material: i }] });
		j.scenes[0].nodes.push(j.nodes.push({ name, mesh: i, translation: [5 * (i % 12), 5 * Math.floor(i / 12), 0] }) - 1);
		i++;
	}
	ecrire(join(sortie, "images.glb"), j, Buffer.concat(bouts));
	console.log(i, "images");
}

const noms = readdirSync(source);
for (const n of noms) if (/^(map|modeles)_.*\.glb$/.test(n)) retourner(n);
for (const n of noms) if (/^(Ciel|Menus)_.*\.png$/.test(n)) images.set(n.slice(0, -4), readFileSync(join(source, n)));
planches();
