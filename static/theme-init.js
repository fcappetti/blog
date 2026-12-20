const preference =
  window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
const theme = localStorage.getItem("theme") || preference;

document.documentElement.dataset.theme = theme;
