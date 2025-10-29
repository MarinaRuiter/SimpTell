// See the Tailwind configuration guide for advanced usage
// https://tailwindcss.com/docs/configuration

const plugin = require("tailwindcss/plugin")

module.exports = {
  content: [
    "./js/**/*.js",
    "../lib/aphasiatherapy_simptell_web.ex",
    "../lib/aphasiatherapy_simptell_web/**/*.*ex"
  ],
  theme: {
    fontFamily: {
      sans: ['Helvetica', 'sans-serif']
    },
    extend: {
      borderRadius: {
        "super": "14px",
      },
      colors: {
        brand: "#FD4F00",
        "brand-primary-300": "#5CBAF0",
        "brand-primary-500": "#0096D6",
        "brand-primary-700": "#0073AC",
        "brand-secondary-200": "#AF1C4D",
        "brand-secondary-300": "#D47A98",
        "neutral-200": "#F5F2F2",
        "neutral-500": "#DDD9D7",
        "neutral-600": "#9DA8B6",
        "neutral-700": "#72808E",
        "success-500": "#01BE8E",
        "danger-500": "#EB5756",
        "alert-500": "#FFCE3D"
      }
    },
  },
  plugins: [
    require("@tailwindcss/forms"),
    // Allows prefixing tailwind classes with LiveView classes to add rules
    // only when LiveView classes are applied, for example:
    //
    //     <div class="phx-click-loading:animate-ping">
    //
    plugin(({ addVariant }) => addVariant("phx-no-feedback", [".phx-no-feedback&", ".phx-no-feedback &"])),
    plugin(({ addVariant }) => addVariant("phx-click-loading", [".phx-click-loading&", ".phx-click-loading &"])),
    plugin(({ addVariant }) => addVariant("phx-submit-loading", [".phx-submit-loading&", ".phx-submit-loading &"])),
    plugin(({ addVariant }) => addVariant("phx-change-loading", [".phx-change-loading&", ".phx-change-loading &"]))
  ]
}
