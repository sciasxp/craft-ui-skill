// expect: color tokens brand #0b7285 (1 use) and brand-600 #0a6475 (0 uses); radius token card 14px (1 use);
// font token display Fraunces (0 uses). The content globs hold braces that must not unbalance the parse.
module.exports = {
  content: ["./src/**/*.{js,tsx}"],
  theme: {
    extend: {
      colors: { brand: { DEFAULT: "#0b7285", 600: "#0a6475" } },
      borderRadius: { card: "14px" },
      fontFamily: { display: ["Fraunces", "serif"] },
    },
  },
};
