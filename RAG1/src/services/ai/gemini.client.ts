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
