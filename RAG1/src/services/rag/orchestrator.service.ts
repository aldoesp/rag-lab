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
 * Moteur sélectionné : LangChain JS (recommandé)
 */
export async function runRagPipeline(_question: string): Promise<RagAnswer> {
  throw new Error("Pipeline RAG non implémenté : commence par le pipeline d'indexation.");
}
