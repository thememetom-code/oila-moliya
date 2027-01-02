{{flutter_js}}
{{flutter_build_config}}

// Keeps the green loading screen up until the app has drawn itself.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    const loading = document.getElementById('loading');
    if (loading) loading.remove();
  },
});
