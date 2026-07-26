(function () {
  const callbacks = new Map();
  let callbackId = 0;

  function exec(command, options) {
    if (!window.ksu || typeof window.ksu.exec !== "function") {
      return Promise.reject(new Error("当前管理器未提供 Root WebUI 接口"));
    }
    return new Promise((resolve) => {
      const name = `__fontStudioCallback${callbackId++}`;
      callbacks.set(name, true);
      window[name] = (errno, stdout, stderr) => {
        delete window[name];
        callbacks.delete(name);
        resolve({ errno: Number(errno), stdout: stdout || "", stderr: stderr || "" });
      };
      try {
        window.ksu.exec(command, JSON.stringify(options || {}), name);
      } catch (error) {
        delete window[name];
        callbacks.delete(name);
        throw error;
      }
    });
  }

  function nativeToast(message) {
    if (window.ksu && typeof window.ksu.toast === "function") {
      window.ksu.toast(String(message));
    }
  }

  window.RootBridge = {
    available: Boolean(window.ksu && typeof window.ksu.exec === "function"),
    exec,
    toast: nativeToast
  };
})();
