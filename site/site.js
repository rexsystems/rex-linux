const root = document.documentElement;
const theme = document.querySelector('.theme');
const themeColor = document.querySelector('meta[name="theme-color"]');

function syncTheme() {
  const dark = root.dataset.theme === 'dark';
  theme.setAttribute('aria-pressed', String(dark));
  themeColor.content = dark ? '#151411' : '#f8f5ed';
}
syncTheme();
theme.hidden = false;
theme.addEventListener('click', () => {
  root.dataset.theme = root.dataset.theme === 'dark' ? 'light' : 'dark';
  syncTheme();
  try { localStorage.setItem('rex-theme', root.dataset.theme); } catch {}
});

const header = document.querySelector('.top');
const menu = header.querySelector('.menu');
const nav = header.querySelector('nav');

function setMenu(open) {
  nav.classList.toggle('open', open);
  menu.setAttribute('aria-expanded', String(open));
}
menu.hidden = false;
header.classList.add('collapsible');
menu.addEventListener('click', () => {
  const open = !nav.classList.contains('open');
  setMenu(open);
  if (open) nav.querySelector('a').focus({ preventScroll: true });
});
document.addEventListener('click', event => {
  if (!menu.contains(event.target)) setMenu(false);
});
header.addEventListener('focusout', event => {
  if (event.relatedTarget && !header.contains(event.relatedTarget)) setMenu(false);
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && nav.classList.contains('open')) {
    setMenu(false);
    menu.focus();
  }
});

const gallery = document.querySelector('.gallery');
if (gallery) {
  const image = gallery.querySelector('img');
  const choices = gallery.querySelectorAll('.choices a');
  const links = gallery.querySelectorAll('.screen, .expand');
  const viewer = document.querySelector('dialog');
  const full = viewer.querySelector('img');

  // Retain the native full-size image links for modified clicks and without JS.
  function modified(event) {
    return event.ctrlKey || event.metaKey || event.shiftKey || event.altKey;
  }
  for (const choice of choices) {
    choice.addEventListener('click', event => {
      if (modified(event)) return;
      event.preventDefault();
      for (const item of choices) item.removeAttribute('aria-current');
      choice.setAttribute('aria-current', 'true');
      image.src = choice.href;
      image.alt = choice.dataset.alt;
      for (const link of links) {
        link.href = choice.href;
        link.setAttribute('aria-label', 'Enlarge ' + image.alt);
      }
    });
  }
  for (const link of links) {
    link.addEventListener('click', event => {
      if (modified(event) || !viewer.showModal) return;
      event.preventDefault();
      full.src = image.src;
      full.alt = image.alt;
      viewer.querySelector('.original').href = image.src;
      viewer.querySelector('.caption').textContent = image.alt;
      viewer.showModal();
    });
  }
  viewer.addEventListener('click', event => {
    if (event.target === viewer) viewer.close();
  });
}
