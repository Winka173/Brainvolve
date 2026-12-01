if (window.isSecureContext && navigator.onLine && 'serviceWorker' in navigator) {
  const url = new URL('offline-worker.js', document.baseURI);
  navigator.serviceWorker.getRegistration(url).then((registration) => {
    if (!registration) {
      return navigator.serviceWorker.register(url, {updateViaCache: 'none'});
    }
  }).catch((error) => {
    console.warn('Cognivia could not prepare the offline app.', error.name);
  });
}
