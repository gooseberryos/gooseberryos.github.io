/* Gooseberry OS website: theme toggle, mobile menu, screenshot tabs and
 * lightbox, reveal on scroll, copy buttons. Analytics are in analytics.js. */
(function () {
  var root = document.documentElement;
  root.classList.add('js');

  function currentTheme() {
    if (root.dataset.theme) return root.dataset.theme;
    return window.matchMedia('(prefers-color-scheme: light)').matches ? 'light' : 'dark';
  }

  var toggle = document.querySelector('.theme-toggle');
  if (toggle) {
    toggle.addEventListener('click', function () {
      var next = currentTheme() === 'dark' ? 'light' : 'dark';
      root.dataset.theme = next;
      try { localStorage.setItem('theme', next); } catch (e) {}
    });
  }

  var navToggle = document.querySelector('.nav-toggle');
  var nav = document.getElementById('site-nav');
  if (navToggle && nav) {
    navToggle.addEventListener('click', function () {
      var open = nav.classList.toggle('open');
      navToggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    nav.addEventListener('click', function (e) {
      if (e.target.closest('a')) {
        nav.classList.remove('open');
        navToggle.setAttribute('aria-expanded', 'false');
      }
    });
  }

  /* Screenshot tabs: without JS every panel shows, one under the other */
  document.querySelectorAll('[role="tablist"]').forEach(function (list) {
    var tabs = Array.prototype.slice.call(list.querySelectorAll('[role="tab"]'));
    function select(tab, focus) {
      tabs.forEach(function (t) {
        var on = t === tab;
        t.setAttribute('aria-selected', on ? 'true' : 'false');
        t.tabIndex = on ? 0 : -1;
        var p = document.getElementById(t.getAttribute('aria-controls'));
        if (p) p.hidden = !on;
      });
      if (focus) tab.focus();
    }
    tabs.forEach(function (t, i) {
      t.addEventListener('click', function () { select(t, false); });
      t.addEventListener('keydown', function (e) {
        var n = null;
        if (e.key === 'ArrowRight') n = tabs[(i + 1) % tabs.length];
        if (e.key === 'ArrowLeft') n = tabs[(i - 1 + tabs.length) % tabs.length];
        if (e.key === 'Home') n = tabs[0];
        if (e.key === 'End') n = tabs[tabs.length - 1];
        if (n) { e.preventDefault(); select(n, true); }
      });
    });
    if (tabs.length) select(tabs[0], false);
  });

  /* Lightbox for screenshots marked data-zoom */
  var box = null;
  function closeBox() { if (box) { box.hidden = true; document.body.style.overflow = ''; } }
  document.addEventListener('click', function (e) {
    var img = e.target.closest('img[data-zoom]');
    if (!img) return;
    if (!box) {
      box = document.createElement('div');
      box.className = 'lightbox';
      box.setAttribute('role', 'dialog');
      box.setAttribute('aria-modal', 'true');
      box.setAttribute('aria-label', 'Screenshot');
      box.innerHTML = '<img alt=""><button type="button" aria-label="Close">×</button>';
      box.addEventListener('click', closeBox);
      document.body.appendChild(box);
    }
    var big = box.querySelector('img');
    big.src = img.dataset.zoom;
    big.alt = img.alt;
    box.hidden = false;
    document.body.style.overflow = 'hidden';
    box.querySelector('button').focus();
  });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') closeBox(); });

  /* Reveal sections and fill the memory bars as they come into view */
  var items = document.querySelectorAll('.reveal, .bars');
  if ('IntersectionObserver' in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (en.isIntersecting) { en.target.classList.add('in'); io.unobserve(en.target); }
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
    items.forEach(function (el) { io.observe(el); });
  } else {
    items.forEach(function (el) { el.classList.add('in'); });
  }

  /* Copy buttons on commands and checksums */
  function addCopy(host, text) {
    if (!navigator.clipboard) return;
    var b = document.createElement('button');
    b.type = 'button';
    b.className = 'copy';
    b.textContent = 'Copy';
    b.addEventListener('click', function () {
      navigator.clipboard.writeText(text()).then(function () {
        b.textContent = 'Copied';
        setTimeout(function () { b.textContent = 'Copy'; }, 1600);
      });
    });
    host.appendChild(b);
  }
  document.querySelectorAll('pre.code').forEach(function (pre) {
    addCopy(pre, function () { return pre.querySelector('code').textContent; });
  });
  document.querySelectorAll('.hash').forEach(function (h) {
    addCopy(h, function () { return h.querySelector('code').textContent.trim(); });
  });
})();
