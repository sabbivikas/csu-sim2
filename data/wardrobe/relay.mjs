// Proposed v1 profile extension. The legacy fields retain their existing bounds.
const choices = {
  hatclip: ["claw"], // wardrobe2
  hair: ["crop", "designbuzz", "curtain", "wolf", "mullet", "flow", "space", "butterfly", "knotless", "tips", "afro", "boxbraids", "cornrows", "twists", "taper", "waves", "undercut", "pixie", "topknot"],
  hat: ["bucket", "hijabwrap", "sporthijab", "niqab", "patka", "headscarf", "kippah", "gradcap"],
  top: ["quarterzip", "fleece", "longpuffer", "varsity", "flannel", "graphic", "slip", "kurta", "kameez", "sari", "dashiki", "aodai", "jeogori", "thobe", "gown", "blazer", "polo"],
  bottom: ["baggy", "cargo", "jogger", "legging", "track", "midi", "salwar", "chima", "wide"],
  bag: ["sling", "crossbody", "tote"],
  facialHair: ["chevron", "pencil", "fullbeard"],
  shoes: ["runner", "platform", "slides", "loafers"],
  ceremony: ["gradcap"],
  texture: ["straight", "wavy", "curly", "coily"],
  outerwear: ["longpuffer", "varsity", "fleece", "flannel", "jacket", "puffer", "coat", "longcoat"],
  textile: ["stripe", "plaid", "print"],
  audio: ["headphones", "earbuds"],
  hearing: ["pair"],
  gloves: ["mittens"],
  wrist: ["rings", "watch", "bangle"],
  earring: ["studs"],
  nose: ["nosering"],
  forehead: ["bindi"],
  cut: ["boxed", "waisted", "relaxed"],
  neckwear: ["chain", "keffiyeh"],
  scarf: ["yes"],
  makeup: ["rose", "berry"], // wardrobe2
};

export function wardrobe(raw) {
  if (!raw || raw.v !== 1) return undefined;
  const out = { v: 1 };
  if (raw.dyes2 && typeof raw.dyes2 === "object") { // wardrobe2
    const dyes = {};
    for (const key of ["topColor","pants","shoeColor","hatColor","hairColor","outerColor"]) {
      const v = raw.dyes2[key];
      if (Number.isInteger(v) && v >= 0 && v <= 0xffffff) dyes[key] = v;
    }
    if (Object.keys(dyes).length) out.dyes2 = dyes;
  }
  for (const [key, values] of Object.entries(choices)) {
    if (values.includes(raw[key])) out[key] = raw[key];
  }
  for (const [key, max] of [
    ["outerColor", 0xffffff],
    ["eyes", 5],
    ["features", 7],
  ]) {
    if (Number.isInteger(raw[key]) && raw[key] >= 0 && raw[key] <= max) out[key] = raw[key];
  }
  for (const group of [
    "gloves",
    "bag",
    "audio",
    "hearing",
    "earring",
    "nose",
    "forehead",
    "scarf",
    "wrist",
    "neckwear",
    "glasses",
    "lanyard",
  ]) {
    const key = group + "Color";
    if (Number.isInteger(raw[key]) && raw[key] >= 0 && raw[key] <= 0xffffff) out[key] = raw[key];
  }
  return Object.keys(out).length > 1 ? out : undefined;
}

// 0 is an unmodified renderer, 1 draws the built-in mask, 2 draws a niqab.
export function covered(look) {
  return look?.hat === "facecover" || look?.hat === "niqab" || look?.wardrobe?.hat === "niqab";
}

export function appearance(look, capability) {
  if (!covered(look)) return look;
  if (capability === 2) return look;
  if (capability === 1) return { hat: "facecover", name: look.name || "" };
  return null;
}
