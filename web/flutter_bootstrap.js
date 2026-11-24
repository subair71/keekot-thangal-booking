{{flutter_js}}
{{flutter_build_config}}

const splash = document.getElementById('loading');
window.addEventListener('maqam-surface-ready', () => {
  // Give the browser a paint with the Flutter canvas behind the splash.
  requestAnimationFrame(() => requestAnimationFrame(() => {
    if (!splash) return;
    splash.classList.add('is-ready');
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
      splash.remove();
    } else {
      // Also cleans up when a background tab skips transition events.
      setTimeout(() => splash.remove(), 180);
    }
  }));
}, {once: true});

_flutter.loader.load();
