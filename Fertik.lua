const ADMIN_SECRET = "Stelobat535";

// Список из 20 готовых рабочих ключей
const VALID_KEYS = [
  "LURIMA-9PHL-SCJO-J03M",
  "LURIMA-BDQC-QQOK-X8GQ",
  "LURIMA-W44V-13LE-OI3Y",
  "LURIMA-RHXB-MLWT-3U0M",
  "LURIMA-E6IH-LE3C-G5H7",
  "LURIMA-2H6E-G2DK-C47E",
  "LURIMA-7PES-LBXD-19YT",
  "LURIMA-TIIN-EBM2-W7UW",
  "LURIMA-IXUJ-N4XC-Q0H8",
  "LURIMA-NHTP-2N3G-G3MD",
  "LURIMA-2IQN-FX60-88OA",
  "LURIMA-PBA2-YGGA-0ET5",
  "LURIMA-FMC3-HITR-0G5I",
  "LURIMA-N46N-Y6HN-8JEL",
  "LURIMA-OV3V-X51B-47J6",
  "LURIMA-2Z91-POKR-ILDT",
  "LURIMA-5WC5-94W4-MHIK",
  "LURIMA-FXV3-58M3-C3LS",
  "LURIMA-TF1S-TF5W-HLGL",
  "LURIMA-5QCX-OVES-C27G"
];

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    // 1. Выдача скрипта инжектору: /script?key=КЛЮЧ
    if (path === "/script") {
      const ua = request.headers.get("User-Agent") || "";
      if (ua.includes("Mozilla") || !ua.includes("Roblox")) {
        return new Response("Access Denied", { status: 403 });
      }

      const key = url.searchParams.get("key");
      if (!key) {
        return new Response('game.Players.LocalPlayer:Kick("Введите ключ!")');
      }

      // Проверяем, есть ли ключ в списке 20 ключей или в базе KV
      let isBuiltIn = VALID_KEYS.includes(key);
      let rawData = env.DB ? await env.DB.get(key) : null;

      if (!isBuiltIn && !rawData) {
        return new Response('game.Players.LocalPlayer:Kick("Неверный ключ!")');
      }

      // Привязка к устройству (HWID), если подключена база DB
      if (env.DB) {
        const data = rawData ? JSON.parse(rawData) : { hwid: null };
        const hwid = request.headers.get("Fingerprint") ||
                     request.headers.get("Syn-Fingerprint") ||
                     request.headers.get("Exploit-Guid") ||
                     request.headers.get("Flux-Fingerprint") ||
                     request.headers.get("Delta-Fingerprint") ||
                     request.headers.get("Codex-Fingerprint");

        if (hwid) {
          if (!data.hwid) {
            data.hwid = hwid;
            await env.DB.put(key, JSON.stringify(data));
          } else if (data.hwid !== hwid) {
            return new Response('game.Players.LocalPlayer:Kick("Ключ привязан к другому устройству!")');
          }
        }
      }

      const scriptCode = env.DB ? await env.DB.get("MAIN_SCRIPT") : null;
      return new Response(scriptCode || 'warn("Скрипт MAIN_SCRIPT не загружен в базу KV")');
    }

    // 2. Генератор дополнительных ключей (если 20 штук закончатся)
    if (path === "/gen" && env.DB) {
      if (url.searchParams.get("secret") !== ADMIN_SECRET) {
        return new Response("Неверный пароль", { status: 403 });
      }
      const count = Math.min(parseInt(url.searchParams.get("count") || "1"), 500);
      const keys = [];
      for (let i = 0; i < count; i++) {
        const part = () => Math.random().toString(36).substring(2, 6).toUpperCase();
        const newKey = `LURIMA-${part()}-${part()}-${part()}`;
        await env.DB.put(newKey, JSON.stringify({ hwid: null }));
        keys.push(newKey);
      }
      return new Response(keys.join("\n"));
    }

    return new Response("Not Found", { status: 404 });
  }
};
