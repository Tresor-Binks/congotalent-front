// CongoTalent : installation sur l'appareil et notifications push (Web Push).
(function () {
  'use strict';
  const ua = navigator.userAgent;
  const isIos = /iPad|iPhone|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  const isAndroid = /Android/.test(ua);
  const isFirefox = /Firefox|FxiOS/.test(ua);
  const isMacSafari = !isIos && /Macintosh/.test(ua) && /Safari/.test(ua) && !/Chrome|Chromium|Edg|OPR|Firefox/.test(ua);
  const inAppBrowser = /FBAN|FBAV|Instagram|Line\/|; wv\)/.test(ua);
  const standalone = () =>
    window.matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
  const WEEK = 7 * 24 * 3600 * 1000;

  // Stockage indisponible en navigation privée : on s'en passe.
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch (_) { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch (_) {} },
  };
  const snoozed = (k) => Date.now() - Number(store.get(k) || 0) < WEEK;
  const pushSupported = () =>
    'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;

  let deferred = null;       // invitation d'installation fournie par le navigateur
  let layer = null;          // fenêtre affichée
  let layerKind = '';
  let handlers = null;       // fonctions fournies par l'application
  let session = { loggedIn: false, key: '' };
  let pendingRoute = new URLSearchParams(location.search).get('ouvrir');

  const registration = 'serviceWorker' in navigator
    ? navigator.serviceWorker.register('sw.js').then(() => navigator.serviceWorker.ready).catch(() => null)
    : Promise.resolve(null);

  // ---------------------------------------------------------------- Fenêtres
  const SHARE = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3v12M8 7l4-4 4 4M7 11H6a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-6a2 2 0 0 0-2-2h-1"/></svg>';
  const ADD = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="4"/><path d="M12 8v8M8 12h8"/></svg>';

  function close() {
    if (layer) layer.remove();
    layer = null;
    layerKind = '';
  }

  function open(kind, { title, text, steps, action, onAction, later }) {
    close();
    layerKind = kind;
    layer = document.createElement('div');
    layer.className = 'ct-layer';
    // Contenu entièrement écrit ici : aucune donnée extérieure.
    layer.innerHTML =
      '<div class="ct-card" tabindex="-1" role="dialog" aria-modal="true" aria-labelledby="ct-title">' +
      '<button class="ct-close" type="button" aria-label="Fermer">×</button>' +
      '<div class="ct-head"><img src="icons/icon-192.png" alt=""><h2 id="ct-title">' + title + '</h2></div>' +
      '<p>' + text + '</p>' +
      (steps ? '<ol class="ct-steps">' + steps.map((s, i) =>
        '<li><span class="ct-num">' + (i + 1) + '</span><span>' + s + '</span></li>').join('') + '</ol>' : '') +
      (action ? '<button class="ct-btn" type="button" data-action>' + action + '</button>' : '') +
      (later ? '<button class="ct-btn ct-quiet" type="button" data-later>' + later + '</button>' : '') +
      '</div>';
    const dismiss = () => {
      store.set('ct.' + kind + '.later', String(Date.now()));
      close();
      if (kind === 'install') offerPush();
    };
    layer.querySelector('.ct-close').onclick = dismiss;
    const quiet = layer.querySelector('[data-later]');
    if (quiet) quiet.onclick = dismiss;
    const main = layer.querySelector('[data-action]');
    if (main) main.onclick = onAction;
    layer.onclick = (e) => { if (e.target === layer) dismiss(); };
    layer.onkeydown = (e) => { if (e.key === 'Escape') dismiss(); };
    document.body.appendChild(layer);
    layer.querySelector('.ct-card').focus({ preventScroll: true });
  }

  // ------------------------------------------------------------ Installation
  function instructions() {
    const base = { title: 'Installez CongoTalent', later: 'Plus tard' };
    if (isIos) {
      return {
        ...base,
        title: 'Installez CongoTalent sur votre iPhone',
        text: inAppBrowser
          ? 'Ouvrez d’abord cette page dans <b>Safari</b>, puis :'
          : 'Trois gestes et l’application est sur votre écran d’accueil :',
        steps: [
          'Touchez <b>Partager</b> ' + SHARE + ' en bas de Safari (ou <b>•••</b> puis Partager).',
          'Faites défiler et choisissez <b>Sur l’écran d’accueil</b> ' + ADD + '.',
          'Touchez <b>Ajouter</b>. Ouvrez ensuite CongoTalent depuis son icône.',
        ],
        later: 'J’ai compris',
      };
    }
    if (isMacSafari) {
      return {
        ...base,
        text: 'Ajoutez l’application à votre Mac :',
        steps: ['Dans la barre de menus de Safari, ouvrez <b>Fichier</b>.', 'Choisissez <b>Ajouter au Dock</b>, puis <b>Ajouter</b>.'],
        later: 'J’ai compris',
      };
    }
    if (isFirefox && isAndroid) {
      return {
        ...base,
        text: 'Ajoutez l’application à votre téléphone :',
        steps: ['Touchez le menu <b>⋮</b> de Firefox.', 'Choisissez <b>Ajouter à l’écran d’accueil</b> ou <b>Installer</b>.'],
        later: 'J’ai compris',
      };
    }
    if (isFirefox) {
      return {
        ...base,
        text: 'Firefox n’installe pas les applications web comme les autres navigateurs. Ouvrez cette adresse dans <b>Chrome</b> ou <b>Edge</b> pour la télécharger.',
        later: 'J’ai compris',
      };
    }
    return {
      ...base,
      text: 'Ouvrez le menu de votre navigateur et choisissez <b>Installer l’application</b>. Si elle est déjà installée, ouvrez-la depuis son icône.',
      later: 'J’ai compris',
    };
  }

  function showInstall() {
    if (standalone()) return;
    if (!deferred) return open('install', instructions());
    open('install', {
      title: 'Téléchargez CongoTalent',
      text: 'Installez l’application sur cet appareil : une icône, un accès direct, en plein écran.',
      action: 'Télécharger l’application',
      later: 'Plus tard',
      onAction: async () => {
        const prompt = deferred;
        close();
        if (!prompt) return;
        deferred = null;           // une invitation ne sert qu'une fois
        prompt.prompt();
        const choice = await prompt.userChoice;
        if (choice.outcome !== 'accepted') store.set('ct.install.later', String(Date.now()));
        offerPush();
      },
    });
  }

  function offerInstall() {
    if (standalone() || snoozed('ct.install.later') || layer) return;
    // Chrome, Edge… : on attend leur signal. Ailleurs : on explique la marche à suivre.
    if (deferred || isIos || isMacSafari || isFirefox) showInstall();
  }

  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault();
    deferred = e;
    if (document.body) setTimeout(offerInstall, 600);
  });
  window.addEventListener('appinstalled', () => { deferred = null; close(); });

  // ----------------------------------------------------------- Notifications
  const bytes = (text) => Uint8Array.from(
    atob(text.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - (text.length % 4)) % 4)),
    (c) => c.charCodeAt(0));

  async function subscribe() {
    const worker = await registration;
    if (!worker || !session.key || !handlers) return;
    let sub = await worker.pushManager.getSubscription();
    // La clé du serveur a changé : l'ancien abonnement ne sert plus.
    if (sub && sub.options.applicationServerKey) {
      const old = new Uint8Array(sub.options.applicationServerKey);
      if (old.join() !== bytes(session.key).join()) { await sub.unsubscribe(); sub = null; }
    }
    sub = sub || await worker.pushManager.subscribe({
      userVisibleOnly: true, applicationServerKey: bytes(session.key),
    });
    const data = sub.toJSON();
    if (session.loggedIn) handlers.onSubscription(data.endpoint, data.keys.p256dh, data.keys.auth);
  }

  function showPush() {
    const info = { title: 'Notifications', later: 'Fermer' };
    if (!pushSupported()) {
      return open('push', isIos && !standalone()
        ? { ...info, text: 'Sur iPhone (iOS 16.4 ou plus récent), installez d’abord CongoTalent sur l’écran d’accueil, puis ouvrez l’application et activez les notifications.' }
        : { ...info, text: 'Ce navigateur ne prend pas en charge les notifications.' });
    }
    if (!session.key) return open('push', { ...info, text: 'Les notifications ne sont pas encore activées sur le serveur.' });
    if (Notification.permission === 'denied') {
      return open('push', { ...info, text: 'Les notifications sont bloquées. Autorisez-les pour CongoTalent dans les réglages du navigateur ou du téléphone.' });
    }
    if (Notification.permission === 'granted') {
      subscribe().catch(() => {});
      return open('push', { ...info, text: 'Les notifications sont activées sur cet appareil.' });
    }
    open('push', {
      title: 'Ne manquez aucune opportunité',
      text: 'Recevez les candidatures, les réponses et les nouvelles offres, même quand CongoTalent est fermé.',
      action: 'Activer les notifications',
      later: 'Plus tard',
      // La demande doit suivre directement un geste de l'utilisateur.
      onAction: () => {
        close();
        Notification.requestPermission().then((p) => { if (p === 'granted') return subscribe(); }).catch(() => {});
      },
    });
  }

  function offerPush() {
    if (layer || !session.loggedIn || !session.key || !pushSupported()) return;
    if (Notification.permission === 'default' && !snoozed('ct.push.later')) showPush();
  }

  async function setSession(loggedIn, key) {
    session = { loggedIn, key };
    if (!pushSupported()) return;
    try {
      if (!loggedIn) {
        if (layerKind === 'push') close();
        // Déconnexion : cet appareil ne doit plus rien recevoir de l'ancien compte.
        const worker = await registration;
        const sub = worker && await worker.pushManager.getSubscription();
        if (sub) await sub.unsubscribe();
      } else if (Notification.permission === 'granted') {
        await subscribe();
      } else {
        setTimeout(offerPush, 1500);
      }
    } catch (_) { /* Nouvel essai à la prochaine actualisation. */ }
  }

  if ('serviceWorker' in navigator) {
    navigator.serviceWorker.addEventListener('message', (event) => {
      const data = event.data || {};
      if (!handlers) return;
      if (data.type === 'open') handlers.onOpen(data.route);
      if (data.type === 'received') handlers.onReceived(data.title);
    });
  }

  // ------------------------------------------------------------- Application
  window.ctPwa = {
    connect(onSubscription, onReceived, onOpen) {
      handlers = { onSubscription, onReceived, onOpen };
      if (pendingRoute && pendingRoute.startsWith('/')) {
        const route = pendingRoute;
        pendingRoute = null;
        history.replaceState(null, '', location.pathname + location.hash);
        setTimeout(() => onOpen(route), 3000);
      }
    },
    setSession,
    showInstall,
    showPush,
    isStandalone: standalone,
  };

  window.addEventListener('flutter-first-frame', () => {
    const splash = document.getElementById('splash');
    if (splash) splash.remove();
  });
  window.addEventListener('DOMContentLoaded', () => setTimeout(offerInstall, 2500));
})();
