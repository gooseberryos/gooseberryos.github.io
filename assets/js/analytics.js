/* Gooseberry OS website: Google Analytics (GA4) bootstrap.
 * The page view is queued at once; Google's gtag.js (about 190 KB, from
 * its CDN) is loaded only after the page has loaded, so it never competes
 * with the page's own text, styles, font and pictures. */
window.dataLayer = window.dataLayer || [];
function gtag() { dataLayer.push(arguments); }
gtag('js', new Date());
gtag('config', 'G-JZ30LJP7L7');
(function () {
  function load() {
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://www.googletagmanager.com/gtag/js?id=G-JZ30LJP7L7';
    document.head.appendChild(s);
  }
  if (document.readyState === 'complete') load();
  else window.addEventListener('load', function () { setTimeout(load, 0); });
})();
