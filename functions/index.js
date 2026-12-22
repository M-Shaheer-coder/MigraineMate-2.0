const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const { GoogleGenerativeAI } = require('@google/generative-ai');
const { initializeApp } = require('firebase-admin/app');

initializeApp();
const geminiKey = defineSecret('GEMINI_API_KEY');

exports.askGemini = onCall({ secrets: [geminiKey], region: 'us-central1' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in.');
  const question = String(request.data?.question || '').trim();
  if (!question || question.length > 2000) {
    throw new HttpsError('invalid-argument', 'Question must be between 1 and 2000 characters.');
  }
  const genAI = new GoogleGenerativeAI(geminiKey.value());
  const model = genAI.getGenerativeModel({ model: 'gemini-2.0-flash' });
  const prompt = `You are MigraineMate, an educational wellness assistant. You are not a doctor. Do not diagnose, prescribe, recommend changing medication, or claim certainty about triggers. Encourage professional medical care for concerning symptoms. For sudden severe headache, new weakness, confusion, fainting, vision loss, fever with stiff neck, or other emergency symptoms, advise urgent emergency medical care. Keep answers clear, cautious, and concise. User question: ${question}`;
  try {
    const result = await model.generateContent(prompt);
    return { answer: result.response.text() };
  } catch (error) {
    console.error('Gemini request failed', error);
    throw new HttpsError('internal', 'The AI assistant is temporarily unavailable.');
  }
});
