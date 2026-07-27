import { Router } from "express";

export const healthRouter = Router();

healthRouter.get("/", (_request, response) => {
  response.status(200).json({
    success: true,
    status: "healthy",
    application: "rag1",
    stack: {
      language: "TypeScript",
      framework: "Express 5",
      rag: "LangChain JS (recommandé)",
      ai: "Google Gemini (recommandé)",
      vectorStore: "Supabase PostgreSQL + pgvector (recommandé)"
    },
    timestamp: new Date().toISOString()
  });
});
