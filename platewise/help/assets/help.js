// Platewise help (CR-10). Theme, section scrolling and reduced-motion clips.
// No framework, no network.
(function () {
  "use strict";

  var root = document.documentElement;

  function setTheme(theme) {
    if (theme === "light" || theme === "dark") root.setAttribute("data-theme", theme);
  }

  function scrollTo(id, smooth) {
    var el = id && document.getElementById(id);
    if (!el) return;
    el.scrollIntoView({ behavior: smooth ? "smooth" : "auto", block: "start" });
    // Replace, don't push: back should leave help, not step through topics.
    history.replaceState(null, "", "#" + id);
  }

  // Website: ?theme=light|dark, otherwise the stylesheet follows the system.
  var params = new URLSearchParams(location.search);
  setTheme(params.get("theme"));

  // The app calls Help.open(section, theme) once the page has loaded.
  window.Help = {
    open: function (section, theme) {
      setTheme(theme);
      scrollTo(section, false);
    },
  };

  document.addEventListener("click", function (e) {
    var a = e.target.closest && e.target.closest('a[href^="#"]');
    if (!a) return;
    e.preventDefault();
    scrollTo(a.getAttribute("href").slice(1), true);
  });

  // Reduced motion: show each clip's still poster with a Play button.
  if (window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches) {
    document.querySelectorAll("img[data-poster]").forEach(function (img) {
      var clip = img.getAttribute("src");
      img.setAttribute("src", img.getAttribute("data-poster"));
      var button = document.createElement("button");
      button.type = "button";
      button.className = "play";
      button.textContent = root.lang === "de" ? "Abspielen" : "Play";
      button.addEventListener("click", function () {
        img.setAttribute("src", clip);
        button.remove();
      });
      img.insertAdjacentElement("afterend", button);
    });
  }

  if (location.hash) scrollTo(location.hash.slice(1), false);
})();
