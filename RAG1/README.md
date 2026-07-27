# rag1

Backend RAG généré avec **create-rag-backend.sh**.

## Stack sélectionnée

- Langage : TypeScript (recommandé)
- Framework : Express 5 (recommandé)
- Orchestration RAG : LangChain JS (recommandé)
- Fournisseur IA : Google Gemini (recommandé)
- Base vectorielle : Supabase PostgreSQL + pgvector (recommandé)
- Gestionnaire : npm

## Démarrage

```bash
cp .env.example .env
npm install
npm run dev
```

Puis ouvre :

```text
http://localhost:3000/api/health
```

## Ordre de développement conseillé

1. Tester `/api/health`.
2. Configurer les variables de `.env`.
3. Implémenter le chargement des documents.
4. Implémenter le chunking.
5. Générer et stocker les embeddings.
6. Implémenter le retrieval.
7. Construire le contexte et le prompt.
8. Appeler le LLM.
9. Ajouter les routes `/api/documents/index` et `/api/chat`.
