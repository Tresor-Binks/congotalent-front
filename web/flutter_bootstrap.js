{{flutter_js}}
{{flutter_build_config}}

// L'application est affichée dans #app : pleine page sur téléphone, colonne
// centrée sur ordinateur. Le service worker est le nôtre (sw.js).
_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const app = await engineInitializer.initializeEngine({
      hostElement: document.getElementById('app'),
    });
    await app.runApp();
  },
});
