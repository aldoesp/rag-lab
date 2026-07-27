#!/usr/bin/env bash

set -Eeuo pipefail

# -----------------------------------------------------------------------------
# create-rag-backend.sh
# Générateur interactif d'un backend RAG Node.js, inspiré de create-vite.
# Compatible Linux/macOS/WSL. Requiert Bash et Node.js >= 20.
# -----------------------------------------------------------------------------

BOLD='\033[1m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
RESET='\033[0m'

info()    { printf "%bℹ%b %s\n" "$CYAN" "$RESET" "$*"; }
success() { printf "%b✔%b %s\n" "$GREEN" "$RESET" "$*"; }
warn()    { printf "%b⚠%b %s\n" "$YELLOW" "$RESET" "$*"; }
fatal()   { printf "%b✖%b %s\n" "$RED" "$RESET" "$*" >&2; exit 1; }

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

ask_choice() {
  local prompt="$1"
  shift
  local options=("$@")
  local choice

  printf "\n%b%s%b\n" "$BOLD" "$prompt" "$RESET"
  for i in "${!options[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${options[$i]}"
  done

  while true; do
    read -r -p "Choix [1-${#options[@]}] : " choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#options[@]} )); then
      CHOICE="${options[$((choice - 1))]}"
      return 0
    fi
    warn "Choix invalide. Entre un nombre entre 1 et ${#options[@]}."
  done
}

ask_yes_no() {
  local prompt="$1"
  local default="${2:-yes}"
  local answer
  local hint="[O/n]"

  [[ "$default" == "no" ]] && hint="[o/N]"

  while true; do
    read -r -p "$prompt $hint : " answer
    answer="${answer:-$default}"
    case "${answer,,}" in
      o|oui|y|yes) ANSWER="yes"; return 0 ;;
      n|non|no)    ANSWER="no"; return 0 ;;
      *) warn "Réponds par oui ou non." ;;
    esac
  done
}

sanitize_package_name() {
  printf '%s' "$1" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9._-]+/-/g; s/^-+//; s/-+$//'
}

write_file() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path"
}

install_packages() {
  local kind="$1"
  shift
  local packages=("$@")

  ((${#packages[@]} == 0)) && return 0

  case "$PACKAGE_MANAGER" in
    npm)
      if [[ "$kind" == "dev" ]]; then
        npm install --save-dev "${packages[@]}"
      else
        npm install "${packages[@]}"
      fi
      ;;
    pnpm)
      if [[ "$kind" == "dev" ]]; then
        pnpm add --save-dev "${packages[@]}"
      else
        pnpm add "${packages[@]}"
      fi
      ;;
    yarn)
      if [[ "$kind" == "dev" ]]; then
        yarn add --dev "${packages[@]}"
      else
        yarn add "${packages[@]}"
      fi
      ;;
    bun)
      if [[ "$kind" == "dev" ]]; then
        bun add --dev "${packages[@]}"
      else
        bun add "${packages[@]}"
      fi
      ;;
    *) fatal "Gestionnaire inconnu : $PACKAGE_MANAGER" ;;
  esac
}

printf "%b\n" "${BOLD}${CYAN}╔══════════════════════════════════════════╗"
printf "%b\n" "║      CREATE RAG BACKEND — Node.js       ║"
printf "%b\n" "╚══════════════════════════════════════════╝${RESET}"
printf "Générateur interactif d'une API RAG moderne.\n"

command_exists node || fatal "Node.js n'est pas installé. Installe Node.js 22 LTS puis relance le script."

NODE_MAJOR="$(node -p "Number(process.versions.node.split('.')[0])")"
if (( NODE_MAJOR < 20 )); then
  fatal "Node.js >= 20 est requis. Version détectée : $(node --version). Node.js 22 est recommandé."
elif (( NODE_MAJOR < 22 )); then
  warn "Node.js $(node --version) détecté. Le projet fonctionnera probablement, mais Node.js 22 est recommandé."
else
  success "Node.js $(node --version) détecté."
fi

read -r -p "Nom du projet [real-rag-backend] : " PROJECT_DIR
PROJECT_DIR="${PROJECT_DIR:-real-rag-backend}"
PROJECT_DIR="${PROJECT_DIR%/}"
[[ -n "$PROJECT_DIR" ]] || fatal "Le nom du projet ne peut pas être vide."

PACKAGE_NAME="$(sanitize_package_name "$(basename "$PROJECT_DIR")")"
[[ -n "$PACKAGE_NAME" ]] || fatal "Le nom du projet ne produit pas un nom npm valide."

if [[ -e "$PROJECT_DIR" ]] && [[ -n "$(find "$PROJECT_DIR" -mindepth 1 -maxdepth 1 2>/dev/null | head -n 1)" ]]; then
  fatal "Le dossier '$PROJECT_DIR' existe déjà et n'est pas vide."
fi

ask_choice "Langage" \
  "TypeScript (recommandé)" \
  "JavaScript"
LANGUAGE="$CHOICE"

ask_choice "Framework HTTP" \
  "Express 5 (recommandé)" \
  "Fastify"
FRAMEWORK="$CHOICE"

ask_choice "Orchestration RAG" \
  "LangChain JS (recommandé)" \
  "Logique personnalisée" \
  "Aucune pour le moment"
RAG_ENGINE="$CHOICE"

ask_choice "Fournisseur IA" \
  "Google Gemini (recommandé)" \
  "Aucun pour le moment"
AI_PROVIDER="$CHOICE"

ask_choice "Base vectorielle" \
  "Supabase PostgreSQL + pgvector (recommandé)" \
  "Qdrant" \
  "Aucune pour le moment"
VECTOR_STORE="$CHOICE"

ask_choice "Gestionnaire de paquets" \
  "npm" \
  "pnpm" \
  "yarn" \
  "bun"
PACKAGE_MANAGER="$CHOICE"

command_exists "$PACKAGE_MANAGER" || fatal "$PACKAGE_MANAGER n'est pas installé ou n'est pas accessible dans le PATH."

ask_yes_no "Initialiser un dépôt Git ?" "yes"
INIT_GIT="$ANSWER"

ask_yes_no "Installer les dépendances maintenant ?" "yes"
INSTALL_NOW="$ANSWER"

if [[ "$LANGUAGE" == TypeScript* ]]; then
  EXT="ts"
  IS_TS="yes"
else
  EXT="js"
  IS_TS="no"
fi

if [[ "$FRAMEWORK" == Express* ]]; then
  FRAMEWORK_ID="express"
else
  FRAMEWORK_ID="fastify"
fi

if [[ "$RAG_ENGINE" == LangChain* ]]; then
  RAG_ID="langchain"
elif [[ "$RAG_ENGINE" == Logique* ]]; then
  RAG_ID="custom"
else
  RAG_ID="none"
fi

if [[ "$AI_PROVIDER" == Google* ]]; then
  AI_ID="gemini"
else
  AI_ID="none"
fi

if [[ "$VECTOR_STORE" == Supabase* ]]; then
  VECTOR_ID="supabase"
elif [[ "$VECTOR_STORE" == Qdrant* ]]; then
  VECTOR_ID="qdrant"
else
  VECTOR_ID="none"
fi

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

info "Création du projet dans $(pwd)"

# -----------------------------------------------------------------------------
# package.json
# -----------------------------------------------------------------------------
if [[ "$IS_TS" == "yes" ]]; then
  cat > package.json <<JSON
{
  "name": "$PACKAGE_NAME",
  "version": "0.1.0",
  "private": true,
  "description": "Backend RAG Node.js généré avec create-rag-backend",
  "type": "module",
  "main": "dist/server.js",
  "engines": {
    "node": ">=20"
  },
  "scripts": {
    "dev": "tsx watch src/server.ts",
    "build": "tsc -p tsconfig.json",
    "start": "node dist/server.js",
    "typecheck": "tsc --noEmit"
  }
}
JSON
else
  cat > package.json <<JSON
{
  "name": "$PACKAGE_NAME",
  "version": "0.1.0",
  "private": true,
  "description": "Backend RAG Node.js généré avec create-rag-backend",
  "type": "module",
  "main": "src/server.js",
  "engines": {
    "node": ">=20"
  },
  "scripts": {
    "dev": "node --watch src/server.js",
    "start": "node src/server.js",
    "typecheck": "node --check src/server.js"
  }
}
JSON
fi

# -----------------------------------------------------------------------------
# Configuration TypeScript
# -----------------------------------------------------------------------------
if [[ "$IS_TS" == "yes" ]]; then
  cat > tsconfig.json <<'JSON'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "rootDir": "./src",
    "outDir": "./dist",
    "strict": true,
    "esModuleInterop": true,
    "forceConsistentCasingInFileNames": true,
    "skipLibCheck": true,
    "resolveJsonModule": true,
    "noUncheckedIndexedAccess": true,
    "sourceMap": true
  },
  "include": ["src/**/*.ts"],
  "exclude": ["node_modules", "dist"]
}
JSON
fi

printf '22\n' > .nvmrc

cat > .gitignore <<'EOF'
node_modules/
dist/
.env
.env.*
!.env.example
uploads/*
!uploads/.gitkeep
data/tmp/
*.log
npm-debug.log*
pnpm-debug.log*
yarn-debug.log*
.DS_Store
.idea/
.vscode/
EOF

mkdir -p \
  src/config \
  src/routes \
  src/controllers \
  src/middlewares \
  src/services/ai \
  src/services/database \
  src/services/documents \
  src/services/rag \
  src/types \
  src/utils \
  uploads \
  data/documents

touch uploads/.gitkeep data/documents/.gitkeep

# -----------------------------------------------------------------------------
# Variables d'environnement
# -----------------------------------------------------------------------------
cat > .env.example <<EOF
PORT=3000
NODE_ENV=development
EOF

if [[ "$AI_ID" == "gemini" ]]; then
  cat >> .env.example <<'EOF'

# Google Gemini
GEMINI_API_KEY=
GEMINI_MODEL=
EMBEDDING_MODEL=
EOF
fi

if [[ "$VECTOR_ID" == "supabase" ]]; then
  cat >> .env.example <<'EOF'

# Supabase PostgreSQL + pgvector
SUPABASE_URL=
SUPABASE_SERVICE_ROLE_KEY=
EOF
elif [[ "$VECTOR_ID" == "qdrant" ]]; then
  cat >> .env.example <<'EOF'

# Qdrant
QDRANT_URL=http://localhost:6333
QDRANT_API_KEY=
QDRANT_COLLECTION=document_chunks
EOF
fi

cp .env.example .env

# -----------------------------------------------------------------------------
# Configuration de l'environnement
# -----------------------------------------------------------------------------
if [[ "$IS_TS" == "yes" ]]; then
  ENV_OPTIONAL_TYPE='z.string().optional()'
else
  ENV_OPTIONAL_TYPE='z.string().optional()'
fi

{
  cat <<'EOF'
import "dotenv/config";
import { z } from "zod";

const envSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  PORT: z.coerce.number().int().positive().default(3000),
EOF

  if [[ "$AI_ID" == "gemini" ]]; then
    cat <<EOF
  GEMINI_API_KEY: $ENV_OPTIONAL_TYPE,
  GEMINI_MODEL: $ENV_OPTIONAL_TYPE,
  EMBEDDING_MODEL: $ENV_OPTIONAL_TYPE,
EOF
  fi

  if [[ "$VECTOR_ID" == "supabase" ]]; then
    cat <<EOF
  SUPABASE_URL: $ENV_OPTIONAL_TYPE,
  SUPABASE_SERVICE_ROLE_KEY: $ENV_OPTIONAL_TYPE,
EOF
  elif [[ "$VECTOR_ID" == "qdrant" ]]; then
    cat <<EOF
  QDRANT_URL: z.string().url().default("http://localhost:6333"),
  QDRANT_API_KEY: $ENV_OPTIONAL_TYPE,
  QDRANT_COLLECTION: z.string().default("document_chunks"),
EOF
  fi

  cat <<'EOF'
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error("❌ Variables d'environnement invalides :");
  console.error(parsed.error.flatten().fieldErrors);
  process.exit(1);
}

export const env = parsed.data;
EOF
} > "src/config/env.$EXT"

# -----------------------------------------------------------------------------
# Route health et serveur HTTP
# -----------------------------------------------------------------------------
if [[ "$FRAMEWORK_ID" == "express" ]]; then
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/routes/health.routes.$EXT" <<EOF
import { Router } from "express";

export const healthRouter = Router();

healthRouter.get("/", (_request, response) => {
  response.status(200).json({
    success: true,
    status: "healthy",
    application: "$PACKAGE_NAME",
    stack: {
      language: "TypeScript",
      framework: "Express 5",
      rag: "$RAG_ENGINE",
      ai: "$AI_PROVIDER",
      vectorStore: "$VECTOR_STORE"
    },
    timestamp: new Date().toISOString()
  });
});
EOF
  else
    cat > "src/routes/health.routes.$EXT" <<EOF
import { Router } from "express";

export const healthRouter = Router();

healthRouter.get("/", (_request, response) => {
  response.status(200).json({
    success: true,
    status: "healthy",
    application: "$PACKAGE_NAME",
    stack: {
      language: "JavaScript",
      framework: "Express 5",
      rag: "$RAG_ENGINE",
      ai: "$AI_PROVIDER",
      vectorStore: "$VECTOR_STORE"
    },
    timestamp: new Date().toISOString()
  });
});
EOF
  fi

  cat > "src/routes/index.$EXT" <<'EOF'
import { Router } from "express";
import { healthRouter } from "./health.routes.js";

export const apiRouter = Router();
apiRouter.use("/health", healthRouter);
EOF

  cat > "src/app.$EXT" <<'EOF'
import cors from "cors";
import express from "express";
import { apiRouter } from "./routes/index.js";

export const app = express();

app.disable("x-powered-by");
app.use(cors({ origin: true, credentials: true }));
app.use(express.json({ limit: "2mb" }));
app.use(express.urlencoded({ extended: true }));
app.use("/api", apiRouter);

app.use((_request, response) => {
  response.status(404).json({
    success: false,
    error: "Route introuvable"
  });
});
EOF

  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/server.$EXT" <<'EOF'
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
EOF
  else
    cat > "src/server.$EXT" <<'EOF'
import { app } from "./app.js";
import { env } from "./config/env.js";

const server = app.listen(env.PORT, () => {
  console.log(`🚀 API démarrée sur http://localhost:${env.PORT}`);
  console.log(`🩺 Santé : http://localhost:${env.PORT}/api/health`);
});

function shutdown(signal) {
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
EOF
  fi
else
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/routes/health.routes.$EXT" <<EOF
import type { FastifyPluginAsync } from "fastify";

export const healthRoutes: FastifyPluginAsync = async (app) => {
  app.get("/", async () => ({
    success: true,
    status: "healthy",
    application: "$PACKAGE_NAME",
    stack: {
      language: "TypeScript",
      framework: "Fastify",
      rag: "$RAG_ENGINE",
      ai: "$AI_PROVIDER",
      vectorStore: "$VECTOR_STORE"
    },
    timestamp: new Date().toISOString()
  }));
};
EOF
  else
    cat > "src/routes/health.routes.$EXT" <<EOF
export async function healthRoutes(app) {
  app.get("/", async () => ({
    success: true,
    status: "healthy",
    application: "$PACKAGE_NAME",
    stack: {
      language: "JavaScript",
      framework: "Fastify",
      rag: "$RAG_ENGINE",
      ai: "$AI_PROVIDER",
      vectorStore: "$VECTOR_STORE"
    },
    timestamp: new Date().toISOString()
  }));
}
EOF
  fi

  cat > "src/app.$EXT" <<'EOF'
import cors from "@fastify/cors";
import Fastify from "fastify";
import { healthRoutes } from "./routes/health.routes.js";

export async function buildApp() {
  const app = Fastify({ logger: true });

  await app.register(cors, {
    origin: true,
    credentials: true
  });

  await app.register(healthRoutes, { prefix: "/api/health" });

  app.setNotFoundHandler(async (_request, reply) => {
    return reply.status(404).send({
      success: false,
      error: "Route introuvable"
    });
  });

  return app;
}
EOF

  cat > "src/server.$EXT" <<'EOF'
import { buildApp } from "./app.js";
import { env } from "./config/env.js";

const app = await buildApp();

try {
  await app.listen({ port: env.PORT, host: "0.0.0.0" });
  console.log(`🩺 Santé : http://localhost:${env.PORT}/api/health`);
} catch (error) {
  app.log.error(error);
  process.exit(1);
}

async function shutdown(signal) {
  console.log(`\n${signal} reçu. Arrêt du serveur...`);
  await app.close();
  process.exit(0);
}

process.on("SIGINT", () => void shutdown("SIGINT"));
process.on("SIGTERM", () => void shutdown("SIGTERM"));
EOF
fi

# -----------------------------------------------------------------------------
# Services optionnels
# -----------------------------------------------------------------------------
if [[ "$AI_ID" == "gemini" ]]; then
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/services/ai/gemini.client.$EXT" <<'EOF'
import { GoogleGenAI } from "@google/genai";
import { env } from "../../config/env.js";

let client: GoogleGenAI | undefined;

export function getGeminiClient(): GoogleGenAI {
  if (!env.GEMINI_API_KEY) {
    throw new Error("GEMINI_API_KEY est absente du fichier .env");
  }

  client ??= new GoogleGenAI({ apiKey: env.GEMINI_API_KEY });
  return client;
}
EOF
  else
    cat > "src/services/ai/gemini.client.$EXT" <<'EOF'
import { GoogleGenAI } from "@google/genai";
import { env } from "../../config/env.js";

let client;

export function getGeminiClient() {
  if (!env.GEMINI_API_KEY) {
    throw new Error("GEMINI_API_KEY est absente du fichier .env");
  }

  client ??= new GoogleGenAI({ apiKey: env.GEMINI_API_KEY });
  return client;
}
EOF
  fi
fi

if [[ "$VECTOR_ID" == "supabase" ]]; then
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/services/database/supabase.client.$EXT" <<'EOF'
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { env } from "../../config/env.js";

let client: SupabaseClient | undefined;

export function getSupabaseClient(): SupabaseClient {
  if (!env.SUPABASE_URL || !env.SUPABASE_SERVICE_ROLE_KEY) {
    throw new Error("SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY absente du fichier .env");
  }

  client ??= createClient(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false }
  });

  return client;
}
EOF
  else
    cat > "src/services/database/supabase.client.$EXT" <<'EOF'
import { createClient } from "@supabase/supabase-js";
import { env } from "../../config/env.js";

let client;

export function getSupabaseClient() {
  if (!env.SUPABASE_URL || !env.SUPABASE_SERVICE_ROLE_KEY) {
    throw new Error("SUPABASE_URL ou SUPABASE_SERVICE_ROLE_KEY absente du fichier .env");
  }

  client ??= createClient(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false }
  });

  return client;
}
EOF
  fi

  mkdir -p supabase
  cat > supabase/schema.sql <<'SQL'
-- À adapter à la dimension exacte de ton modèle d'embedding.
create extension if not exists vector with schema extensions;

create table if not exists public.document_chunks (
  id bigint generated by default as identity primary key,
  document_id text not null,
  document_name text not null,
  content text not null,
  chunk_index integer not null,
  metadata jsonb not null default '{}'::jsonb,
  embedding extensions.vector(768),
  created_at timestamptz not null default now(),
  unique (document_id, chunk_index)
);

create or replace function public.match_document_chunks(
  query_embedding extensions.vector(768),
  match_count integer default 5,
  match_threshold double precision default 0.65
)
returns table (
  id bigint,
  document_id text,
  document_name text,
  content text,
  chunk_index integer,
  metadata jsonb,
  similarity double precision
)
language sql
stable
as $$
  select
    dc.id,
    dc.document_id,
    dc.document_name,
    dc.content,
    dc.chunk_index,
    dc.metadata,
    1 - (dc.embedding <=> query_embedding) as similarity
  from public.document_chunks dc
  where 1 - (dc.embedding <=> query_embedding) >= match_threshold
  order by dc.embedding <=> query_embedding
  limit match_count;
$$;
SQL
elif [[ "$VECTOR_ID" == "qdrant" ]]; then
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/services/database/qdrant.client.$EXT" <<'EOF'
import { QdrantClient } from "@qdrant/js-client-rest";
import { env } from "../../config/env.js";

let client: QdrantClient | undefined;

export function getQdrantClient(): QdrantClient {
  client ??= new QdrantClient({
    url: env.QDRANT_URL,
    apiKey: env.QDRANT_API_KEY || undefined
  });

  return client;
}
EOF
  else
    cat > "src/services/database/qdrant.client.$EXT" <<'EOF'
import { QdrantClient } from "@qdrant/js-client-rest";
import { env } from "../../config/env.js";

let client;

export function getQdrantClient() {
  client ??= new QdrantClient({
    url: env.QDRANT_URL,
    apiKey: env.QDRANT_API_KEY || undefined
  });

  return client;
}
EOF
  fi
fi

if [[ "$RAG_ID" != "none" ]]; then
  if [[ "$IS_TS" == "yes" ]]; then
    cat > "src/services/rag/orchestrator.service.$EXT" <<EOF
export interface RagAnswer {
  answer: string;
  usedRag: boolean;
  sources: Array<{
    documentName: string;
    chunkIndex: number;
    score: number;
  }>;
}

/**
 * Point d'entrée du futur pipeline :
 * question → embedding → retrieval → contexte → prompt → LLM → réponse.
 * Moteur sélectionné : $RAG_ENGINE
 */
export async function runRagPipeline(_question: string): Promise<RagAnswer> {
  throw new Error("Pipeline RAG non implémenté : commence par le pipeline d'indexation.");
}
EOF
  else
    cat > "src/services/rag/orchestrator.service.$EXT" <<EOF
/**
 * Point d'entrée du futur pipeline :
 * question → embedding → retrieval → contexte → prompt → LLM → réponse.
 * Moteur sélectionné : $RAG_ENGINE
 */
export async function runRagPipeline(_question) {
  throw new Error("Pipeline RAG non implémenté : commence par le pipeline d'indexation.");
}
EOF
  fi
fi

# Fichiers de responsabilités, volontairement vides pour les prochaines étapes.
touch \
  "src/services/documents/document-loader.service.$EXT" \
  "src/services/rag/chunking.service.$EXT" \
  "src/services/rag/retrieval.service.$EXT" \
  "src/services/rag/context-builder.service.$EXT" \
  "src/controllers/chat.controller.$EXT" \
  "src/controllers/document.controller.$EXT"

# -----------------------------------------------------------------------------
# README
# -----------------------------------------------------------------------------
cat > README.md <<EOF
# $PACKAGE_NAME

Backend RAG généré avec **create-rag-backend.sh**.

## Stack sélectionnée

- Langage : $LANGUAGE
- Framework : $FRAMEWORK
- Orchestration RAG : $RAG_ENGINE
- Fournisseur IA : $AI_PROVIDER
- Base vectorielle : $VECTOR_STORE
- Gestionnaire : $PACKAGE_MANAGER

## Démarrage

\`\`\`bash
cp .env.example .env
$PACKAGE_MANAGER install
$PACKAGE_MANAGER run dev
\`\`\`

Puis ouvre :

\`\`\`text
http://localhost:3000/api/health
\`\`\`

## Ordre de développement conseillé

1. Tester \`/api/health\`.
2. Configurer les variables de \`.env\`.
3. Implémenter le chargement des documents.
4. Implémenter le chunking.
5. Générer et stocker les embeddings.
6. Implémenter le retrieval.
7. Construire le contexte et le prompt.
8. Appeler le LLM.
9. Ajouter les routes \`/api/documents/index\` et \`/api/chat\`.
EOF

# -----------------------------------------------------------------------------
# Dépendances
# -----------------------------------------------------------------------------
PROD_DEPS=(dotenv zod)
DEV_DEPS=()

if [[ "$FRAMEWORK_ID" == "express" ]]; then
  PROD_DEPS+=(express cors)
  if [[ "$IS_TS" == "yes" ]]; then
    DEV_DEPS+=(@types/express @types/cors)
  fi
else
  PROD_DEPS+=(fastify @fastify/cors)
fi

if [[ "$RAG_ID" == "langchain" ]]; then
  PROD_DEPS+=(langchain @langchain/core @langchain/textsplitters)
fi

if [[ "$AI_ID" == "gemini" ]]; then
  PROD_DEPS+=(@google/genai)
fi

if [[ "$VECTOR_ID" == "supabase" ]]; then
  PROD_DEPS+=(@supabase/supabase-js)
elif [[ "$VECTOR_ID" == "qdrant" ]]; then
  PROD_DEPS+=(@qdrant/js-client-rest)
fi

if [[ "$IS_TS" == "yes" ]]; then
  DEV_DEPS+=(typescript tsx @types/node)
fi

# Inscrit toujours les dépendances dans package.json, même si l'utilisateur
# choisit de ne pas les installer immédiatement.
PROD_DEPS_TEXT="$(printf '%s\n' "${PROD_DEPS[@]}")"
DEV_DEPS_TEXT="$(printf '%s\n' "${DEV_DEPS[@]}")"
export PROD_DEPS_TEXT DEV_DEPS_TEXT

node <<'NODE'
import fs from "node:fs";

const packageJson = JSON.parse(fs.readFileSync("package.json", "utf8"));
const prod = (process.env.PROD_DEPS_TEXT ?? "").split("\n").filter(Boolean);
const dev = (process.env.DEV_DEPS_TEXT ?? "").split("\n").filter(Boolean);

packageJson.dependencies = Object.fromEntries(
  [...new Set(prod)].sort().map((name) => [name, "latest"])
);

if (dev.length > 0) {
  packageJson.devDependencies = Object.fromEntries(
    [...new Set(dev)].sort().map((name) => [name, "latest"])
  );
}

fs.writeFileSync("package.json", `${JSON.stringify(packageJson, null, 2)}\n`);
NODE

if [[ "$INSTALL_NOW" == "yes" ]]; then
  info "Installation des dépendances..."
  case "$PACKAGE_MANAGER" in
    npm)  npm install ;;
    pnpm) pnpm install ;;
    yarn) yarn install ;;
    bun)  bun install ;;
  esac
  success "Dépendances installées."
else
  warn "Installation ignorée. Exécute '$PACKAGE_MANAGER install' dans le projet avant de démarrer."
fi

if [[ "$INIT_GIT" == "yes" ]]; then
  if command_exists git; then
    git init -q
    success "Dépôt Git initialisé."
  else
    warn "Git n'est pas installé : initialisation ignorée."
  fi
fi

printf "\n%bProjet créé avec succès.%b\n" "$GREEN$BOLD" "$RESET"
printf "\n  Dossier : %s\n" "$(pwd)"
printf "  API     : http://localhost:3000/api/health\n"
printf "\nCommandes suivantes :\n"
printf "  cd %q\n" "$(pwd)"
if [[ "$INSTALL_NOW" == "no" ]]; then
  printf "  %s install\n" "$PACKAGE_MANAGER"
fi
printf "  %s run dev\n" "$PACKAGE_MANAGER"
printf "\n"

if [[ "$VECTOR_ID" == "supabase" ]]; then
  warn "Le fichier supabase/schema.sql utilise vector(768). Vérifie la dimension réelle du modèle d'embedding avant d'exécuter le SQL."
fi
