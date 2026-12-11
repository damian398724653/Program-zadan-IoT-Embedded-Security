/* Animacje portalu: licznik % i wejście elementów (bez zależności). */
(function () {
  var reduce = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  function countUp(el) {
    var to = parseInt(el.getAttribute("data-count"), 10) || 0;
    if (reduce) { el.textContent = to + "%"; return; }
    var t0 = null, dur = 1400;
    function step(t) {
      if (t0 === null) t0 = t;
      var k = Math.min((t - t0) / dur, 1), e = 1 - Math.pow(1 - k, 3);
      el.textContent = Math.round(to * e) + "%";
      if (k < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }
  function init() {
    document.querySelectorAll(".lab-progress").forEach(function (box) {
      var n = box.querySelector("[data-count]");
      box.classList.remove("is-in");
      void box.offsetWidth;
      box.classList.add("is-in");
      if (n) countUp(n);
    });
  }
  function glitch() {
    var h = document.querySelector(".md-header");
    if (!h || reduce) return;
    h.classList.remove("is-glitch");
    void h.offsetWidth;
    h.classList.add("is-glitch");
    setTimeout(function () { h.classList.remove("is-glitch"); }, 600);
  }
  setTimeout(function () { glitch(); setInterval(glitch, 10000); }, 3500);
  if (window.document$ && document$.subscribe) document$.subscribe(init);
  else document.addEventListener("DOMContentLoaded", init);
})();
