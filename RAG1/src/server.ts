import { app } from "./app.js";
import { env } from "./config/env.js";

const server = app.listen(env.PORT, () => {
  console.log(`🚀 API démarrée sur http://localhost:${env.PORT}`);
  console.log(`🩺 Santé : http://localhost:${env.PORT}/api/health`);
});

function shutdown(signal: string): void {
  console.log(`\n${signal} reçu. Arrêt du serveur...`);
  server.close((error) => {
    if (error) {
      console.error("Erreur pendant l'arrêt :", error);
      process.exit(1);
    }
    process.exit(0);
  });
}

process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));
