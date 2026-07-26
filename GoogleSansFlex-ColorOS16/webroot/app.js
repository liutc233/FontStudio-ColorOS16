(function () {
  "use strict";

  const MODULE = "/data/adb/modules/googlesansflex_coloros16";
  const UPLOAD = `${MODULE}/userdata/upload.part`;
  const bridge = window.RootBridge;
  const selected = { english: null, chinese: null };
  const fileState = { english: null, chinese: null };
  let busy = false;
  let toastTimer;
  let statusInfo = null;
  let moduleMode = "detecting";
  let language = localStorage.getItem("fontStudioLanguage") === "en" ? "en" : "zh";

  const messages = {
    zh: {
      statusTitle: "当前状态",
      refreshAria: "刷新状态",
      moduleLabel: "模块",
      detecting: "检测中",
      active: "运行中",
      detectionFailed: "检测失败",
      previewMode: "预览模式",
      englishFont: "英文字体",
      chineseFont: "中文字体",
      deviceLabel: "设备",
      mountLabel: "启动挂载",
      mountPending: "等待首次重启",
      mountResult: "{ok} 成功 · {failed} 失败",
      replaceTitle: "替换字体",
      fileLimit: "TTF / OTF · 最大 64 MB",
      englishDescription: "替换拉丁字母、数字与西文符号",
      chooseEnglish: "选择英文字体",
      englishHint: "建议使用可变字体",
      englishPreview: "Google Sans Preview",
      englishPreviewSub: "Type makes a difference · 0123456789",
      chineseDescription: "同一文件将用于六档系统字重",
      chooseChinese: "选择中文字体",
      chineseHint: "需要包含简体中文字形",
      chinesePreview: "字体预览，清晰自然",
      chinesePreviewSub: "一加十三 · 轻盈 / 常规 / 粗体",
      transferring: "正在传输",
      transferEnglish: "正在传输英文字体",
      transferChinese: "正在传输中文字体",
      writingComplete: "写入完成",
      applyButton: "应用所选字体",
      applyNote: "应用完成后重启生效；原始 Google Sans Flex 与苹方文件始终保留。",
      actionsTitle: "恢复与维护",
      restoreEnglish: "恢复默认英文",
      restoreChinese: "恢复默认中文",
      pingFangWeights: "PingFang SC 六档字重",
      restoreAll: "全部恢复默认",
      restoreAllSub: "撤销所有自定义字体",
      footer: "Font Studio · by liutc233",
      restartTitle: "字体已经准备好",
      restartMessage: "需要重启手机，系统和应用才会完整加载新字体。",
      restartLater: "稍后重启",
      restartNow: "立即重启",
      switchLanguageAria: "Switch to English",
      managerRequired: "请在支持模块 WebUI 的 Root 管理器中操作",
      openInManager: "请从支持模块 WebUI 的 Root 管理器中打开",
      commandFailed: "命令失败",
      tooLarge: "文件超过 64 MB",
      incomplete: "文件内容不完整",
      invalidFont: "不是有效的 TTF / OTF 字体",
      missingEnglish: "缺少基本英文字母或数字",
      missingChinese: "缺少“中、国、字”等简体中文字形",
      validVariable: "校验通过 · 可变字体",
      validStatic: "校验通过 · 静态字体"
    },
    en: {
      statusTitle: "Current status",
      refreshAria: "Refresh status",
      moduleLabel: "Module",
      detecting: "Checking",
      active: "Active",
      detectionFailed: "Check failed",
      previewMode: "Preview mode",
      englishFont: "Latin font",
      chineseFont: "Chinese font",
      deviceLabel: "Device",
      mountLabel: "Boot mounts",
      mountPending: "Waiting for first reboot",
      mountResult: "{ok} succeeded · {failed} failed",
      replaceTitle: "Replace fonts",
      fileLimit: "TTF / OTF · up to 64 MB",
      englishDescription: "Replaces Latin letters, numbers and symbols",
      chooseEnglish: "Choose Latin font",
      englishHint: "Variable fonts are recommended",
      englishPreview: "Google Sans Preview",
      englishPreviewSub: "Type makes a difference · 0123456789",
      chineseDescription: "One file will be mapped to all six weights",
      chooseChinese: "Choose Chinese font",
      chineseHint: "Must include Simplified Chinese glyphs",
      chinesePreview: "Chinese font preview",
      chinesePreviewSub: "OnePlus 13 · Light / Regular / Bold",
      transferring: "Transferring",
      transferEnglish: "Transferring Latin font",
      transferChinese: "Transferring Chinese font",
      writingComplete: "Write complete",
      applyButton: "Apply selected fonts",
      applyNote: "Reboot to apply. The original Google Sans Flex and PingFang files are always preserved.",
      actionsTitle: "Restore & maintenance",
      restoreEnglish: "Restore default Latin font",
      restoreChinese: "Restore default Chinese font",
      pingFangWeights: "PingFang SC · six weights",
      restoreAll: "Restore all defaults",
      restoreAllSub: "Remove every custom font",
      footer: "Font Studio · by liutc233",
      restartTitle: "Fonts are ready",
      restartMessage: "Reboot your phone so the system and apps can fully load the new fonts.",
      restartLater: "Later",
      restartNow: "Reboot now",
      switchLanguageAria: "切换为中文",
      managerRequired: "Open this page from a Root manager that supports module WebUI",
      openInManager: "Please open this page from a Root manager with module WebUI support",
      commandFailed: "Command failed",
      tooLarge: "The file is larger than 64 MB",
      incomplete: "The file is incomplete",
      invalidFont: "This is not a valid TTF / OTF font",
      missingEnglish: "Basic Latin letters or numbers are missing",
      missingChinese: "Simplified Chinese glyphs such as 中, 国 and 字 are missing",
      validVariable: "Validated · variable font",
      validStatic: "Validated · static font"
    }
  };

  const $ = (id) => document.getElementById(id);
  const applyButton = $("applyButton");
  const progressWrap = $("progressWrap");
  const restartDialog = $("restartDialog");
  const t = (key) => messages[language][key] || key;

  function renderStatus() {
    $("moduleStatus").textContent = t(moduleMode);
    if (statusInfo) {
      $("englishStatus").textContent = statusInfo.english || "Google Sans Flex";
      $("chineseStatus").textContent = statusInfo.chinese || "PingFang SC";
      $("deviceStatus").textContent =
        `${statusInfo.device || "Android"} · Android ${statusInfo.android || ""} (API ${statusInfo.api || "?"})`;
      $("mountStatus").textContent = statusInfo.mounted === "unknown"
        ? t("mountPending")
        : t("mountResult").replace("{ok}", statusInfo.mounted).replace("{failed}", statusInfo.failed);
    } else {
      $("mountStatus").textContent = t("mountPending");
    }
  }

  function renderFileState(kind) {
    const state = fileState[kind];
    const fileName = $(`${kind}FileName`);
    const validation = $(`${kind}Validation`);
    if (!state) {
      fileName.textContent = t(kind === "english" ? "englishHint" : "chineseHint");
      validation.textContent = "";
      validation.classList.remove("error");
      return;
    }
    fileName.textContent = `${state.fileName} · ${state.sizeMb} MB`;
    validation.textContent = `${state.ok ? "✓" : "×"} ${t(state.messageKey)}`;
    validation.classList.toggle("error", !state.ok);
  }

  function applyTranslations() {
    document.documentElement.lang = language === "zh" ? "zh-CN" : "en";
    document.querySelectorAll("[data-i18n]").forEach((element) => {
      if (element.id === "englishFileName" || element.id === "chineseFileName") return;
      element.textContent = t(element.dataset.i18n);
    });
    document.querySelectorAll("[data-i18n-aria]").forEach((element) => {
      element.setAttribute("aria-label", t(element.dataset.i18nAria));
    });
    const languageButton = $("languageButton");
    languageButton.textContent = language === "zh" ? "EN" : "中文";
    languageButton.setAttribute("aria-label", t("switchLanguageAria"));
    renderStatus();
    renderFileState("english");
    renderFileState("chinese");
  }

  function shellQuote(value) {
    return `'${String(value).replace(/'/g, `'\\''`)}'`;
  }

  function showToast(message) {
    const toast = $("toast");
    toast.textContent = message;
    toast.classList.add("show");
    bridge.toast(message);
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove("show"), 2600);
  }

  function parseStatus(text) {
    return Object.fromEntries(
      text.trim().split("\n").filter(Boolean).map((line) => {
        const index = line.indexOf("=");
        return [line.slice(0, index), line.slice(index + 1)];
      })
    );
  }

  async function rootExec(command) {
    const result = await bridge.exec(command);
    if (result.errno !== 0) {
      throw new Error(result.stderr.trim() || `${t("commandFailed")} (${result.errno})`);
    }
    return result.stdout;
  }

  async function refreshStatus() {
    const button = $("refreshButton");
    button.classList.add("loading");
    try {
      if (!bridge.available) {
        moduleMode = "previewMode";
        document.querySelector(".pill").classList.add("error");
        renderStatus();
        return;
      }
      statusInfo = parseStatus(await rootExec(`sh ${MODULE}/fontctl.sh status`));
      moduleMode = "active";
      document.querySelector(".pill").classList.remove("error");
      renderStatus();
    } catch (error) {
      moduleMode = "detectionFailed";
      document.querySelector(".pill").classList.add("error");
      renderStatus();
      showToast(error.message || t("openInManager"));
    } finally {
      button.classList.remove("loading");
    }
  }

  function fontError(key) {
    const error = new Error(t(key));
    error.messageKey = key;
    return error;
  }

  function readTag(view, offset) {
    return String.fromCharCode(
      view.getUint8(offset),
      view.getUint8(offset + 1),
      view.getUint8(offset + 2),
      view.getUint8(offset + 3)
    );
  }

  function cmapHasCodePoint(buffer, codePoint) {
    const view = new DataView(buffer);
    const tables = view.getUint16(4);
    let cmapOffset = -1;
    for (let i = 0; i < tables; i++) {
      const offset = 12 + i * 16;
      if (readTag(view, offset) === "cmap") cmapOffset = view.getUint32(offset + 8);
    }
    if (cmapOffset < 0) return false;
    const count = view.getUint16(cmapOffset + 2);
    for (let i = 0; i < count; i++) {
      const subOffset = cmapOffset + view.getUint32(cmapOffset + 4 + i * 8 + 4);
      const format = view.getUint16(subOffset);
      if (format === 12) {
        const groups = view.getUint32(subOffset + 12);
        for (let g = 0; g < groups; g++) {
          const p = subOffset + 16 + g * 12;
          if (codePoint >= view.getUint32(p) && codePoint <= view.getUint32(p + 4)) return true;
        }
      } else if (format === 4 && codePoint <= 0xffff) {
        const segCount = view.getUint16(subOffset + 6) / 2;
        const endCodes = subOffset + 14;
        const startCodes = endCodes + segCount * 2 + 2;
        for (let s = 0; s < segCount; s++) {
          if (codePoint >= view.getUint16(startCodes + s * 2) &&
              codePoint <= view.getUint16(endCodes + s * 2)) return true;
        }
      }
    }
    return false;
  }

  function hasTable(buffer, wanted) {
    const view = new DataView(buffer);
    const count = view.getUint16(4);
    for (let i = 0; i < count; i++) {
      if (readTag(view, 12 + i * 16) === wanted) return true;
    }
    return false;
  }

  async function validateFile(kind, file) {
    if (file.size > 64 * 1024 * 1024) throw fontError("tooLarge");
    if (file.size < 12) throw fontError("incomplete");
    const buffer = await file.arrayBuffer();
    const magic = new Uint8Array(buffer, 0, 4);
    const isTtf = magic[0] === 0 && magic[1] === 1 && magic[2] === 0 && magic[3] === 0;
    const isOtf = String.fromCharCode(...magic) === "OTTO";
    if (!isTtf && !isOtf) throw fontError("invalidFont");
    const required = kind === "english" ? [0x41, 0x61, 0x30] : [0x4e2d, 0x56fd, 0x5b57];
    if (!required.every((codePoint) => cmapHasCodePoint(buffer, codePoint))) {
      throw fontError(kind === "english" ? "missingEnglish" : "missingChinese");
    }
    return { buffer, variable: hasTable(buffer, "fvar") };
  }

  async function chooseFont(kind, file) {
    try {
      const result = await validateFile(kind, file);
      const family = `FontStudioPreview-${kind}`;
      const fontFace = new FontFace(family, result.buffer);
      await fontFace.load();
      document.fonts.add(fontFace);
      $(`${kind}Preview`).style.fontFamily = `"${family}", sans-serif`;
      selected[kind] = { file, name: file.name.replace(/\.(ttf|otf)$/i, "") };
      fileState[kind] = {
        ok: true,
        fileName: file.name,
        sizeMb: (file.size / 1048576).toFixed(1),
        messageKey: result.variable ? "validVariable" : "validStatic"
      };
    } catch (error) {
      selected[kind] = null;
      fileState[kind] = {
        ok: false,
        fileName: file.name,
        sizeMb: (file.size / 1048576).toFixed(1),
        messageKey: error.messageKey || "invalidFont"
      };
    }
    renderFileState(kind);
    applyButton.disabled = busy || (!selected.english && !selected.chinese);
  }

  function bytesToBase64(bytes) {
    let binary = "";
    const step = 0x8000;
    for (let i = 0; i < bytes.length; i += step) {
      binary += String.fromCharCode(...bytes.subarray(i, i + step));
    }
    return btoa(binary);
  }

  function nameToBase64(name) {
    return bytesToBase64(new TextEncoder().encode(name));
  }

  function setProgress(messageKey, value) {
    progressWrap.hidden = false;
    $("progressText").textContent = t(messageKey);
    $("progressValue").textContent = `${Math.round(value)}%`;
    $("progressBar").style.width = `${value}%`;
  }

  async function uploadAndApply(kind, item, start, span) {
    const bytes = new Uint8Array(await item.file.arrayBuffer());
    const chunkSize = 64 * 1024;
    await rootExec(`mkdir -p ${MODULE}/userdata && : > ${UPLOAD}`);
    for (let offset = 0; offset < bytes.length; offset += chunkSize) {
      const chunk = bytes.subarray(offset, Math.min(offset + chunkSize, bytes.length));
      await rootExec(`printf '%s' ${shellQuote(bytesToBase64(chunk))} | base64 -d >> ${UPLOAD}`);
      setProgress(
        kind === "english" ? "transferEnglish" : "transferChinese",
        start + span * Math.min(1, (offset + chunk.length) / bytes.length)
      );
    }
    await rootExec(`sh ${MODULE}/fontctl.sh apply ${kind} ${shellQuote(nameToBase64(item.name))}`);
  }

  async function applySelected() {
    if (!bridge.available) return showToast(t("managerRequired"));
    const queue = Object.entries(selected).filter(([, item]) => item);
    if (!queue.length || busy) return;
    busy = true;
    applyButton.disabled = true;
    try {
      for (let i = 0; i < queue.length; i++) {
        await uploadAndApply(queue[i][0], queue[i][1], i * (100 / queue.length), 100 / queue.length);
      }
      setProgress("writingComplete", 100);
      selected.english = null;
      selected.chinese = null;
      fileState.english = null;
      fileState.chinese = null;
      renderFileState("english");
      renderFileState("chinese");
      await refreshStatus();
      restartDialog.showModal();
    } catch (error) {
      showToast(error.message);
    } finally {
      busy = false;
      applyButton.disabled = !selected.english && !selected.chinese;
      setTimeout(() => { progressWrap.hidden = true; }, 900);
    }
  }

  async function restore(kind) {
    if (!bridge.available) return showToast(t("managerRequired"));
    if (busy) return;
    busy = true;
    try {
      await rootExec(`sh ${MODULE}/fontctl.sh restore ${kind}`);
      await refreshStatus();
      restartDialog.showModal();
    } catch (error) {
      showToast(error.message);
    } finally {
      busy = false;
    }
  }

  ["english", "chinese"].forEach((kind) => {
    $(`${kind}File`).addEventListener("change", (event) => {
      const file = event.target.files[0];
      if (file) chooseFont(kind, file);
    });
  });
  $("languageButton").addEventListener("click", () => {
    language = language === "zh" ? "en" : "zh";
    localStorage.setItem("fontStudioLanguage", language);
    applyTranslations();
  });
  $("refreshButton").addEventListener("click", refreshStatus);
  applyButton.addEventListener("click", applySelected);
  document.querySelectorAll("[data-restore]").forEach((button) => {
    button.addEventListener("click", () => restore(button.dataset.restore));
  });
  $("laterButton").addEventListener("click", () => restartDialog.close());
  $("rebootButton").addEventListener("click", async () => {
    $("rebootButton").disabled = true;
    try {
      await rootExec(`sh ${MODULE}/fontctl.sh reboot`);
    } catch (error) {
      showToast(error.message);
      $("rebootButton").disabled = false;
    }
  });

  applyTranslations();
  refreshStatus();
})();
