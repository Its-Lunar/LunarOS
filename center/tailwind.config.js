/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{ts,tsx}"],
  theme: {
    extend: {
      fontFamily: { sans: ["Inter", "Segoe UI", "system-ui", "sans-serif"] },
      colors: {
        obsidian: "#07090f",
        surface: "#0d111b",
        card: "#111725",
        line: "#1d273b",
        accent: "#6094f1",
      },
    },
  },
  plugins: [],
};
