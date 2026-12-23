// Asks the browser for a new session and drops it. The probe of camofox-browser
// opens a page instead, and that window covers the one a person is using.
export function createHealthProbe({ newContext, gotoTimeoutMs = 5000 } = {}) {
  return {
    async probe() {
      let timer;
      const late = new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('the browser does not answer')), gotoTimeoutMs);
      });
      const opened = newContext().then((context) => context.close());
      opened.catch(() => {});
      try {
        await Promise.race([opened, late]);
      } finally {
        clearTimeout(timer);
      }
    },
    async dispose() {},
  };
}
