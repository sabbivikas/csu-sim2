// Proposed v1 profile extension. The legacy fields retain their existing bounds.
const choices = {
  hair: ["afro", "boxbraids", "cornrows", "twists", "taper", "waves", "undercut", "pixie", "topknot"],
  hat: ["hijabwrap", "sporthijab", "niqab", "patka", "headscarf", "kippah", "gradcap"],
  top: ["kurta", "kameez", "sari", "dashiki", "aodai", "jeogori", "thobe", "gown", "blazer", "polo"],
  bottom: ["salwar", "chima", "wide"],
  bag: ["tote"],
  facialHair: ["chevron", "pencil", "fullbeard"],
  shoes: ["loafers"],
  ceremony: ["gradcap"],
  texture: ["straight", "wavy", "curly", "coily"],
  outerwear: ["jacket", "puffer", "coat", "longcoat"],
  textile: ["stripe", "plaid", "print"],
  audio: ["headphones", "earbuds"],
  hearing: ["pair"],
  gloves: ["mittens"],
  wrist: ["watch", "bangle"],
  earring: ["studs"],
  nose: ["nosering"],
  forehead: ["bindi"],
  cut: ["boxed", "waisted", "relaxed"],
  neckwear: ["keffiyeh"],
  scarf: ["yes"],
};

export function wardrobe(raw) {
  if (!raw || raw.v !== 1) return undefined;
  const out = { v: 1 };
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
