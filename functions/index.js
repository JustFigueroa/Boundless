const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const { passages } = require('./passages');

const OPENAI_API_KEY = defineSecret('OPENAI_API_KEY');
const MODEL = 'gpt-4o-mini';
const crisisPattern = /suicid|kill myself|self harm|self-harm|hurt myself|end my life|want to die|overdose|immediate danger/i;

function crisisResponse() {
  return {
    topic: 'human support',
    passages: [{
      topic: 'grief',
      reference: 'Psalm 34:18',
      title: 'God is near to the brokenhearted',
      text: 'Yahweh is near to those who have a broken heart, and saves those who have a crushed spirit.',
      reflection: 'Who can you contact right now and ask to stay with you?',
    }],
    explanation: 'You deserve immediate support from a real person. A Bible passage can accompany care, but it should not replace emergency or professional help.',
    reflectionQuestion: 'Who can you contact right now and ask to stay with you?',
    requiresHumanSupport: true,
    safetyMessage: 'If you may hurt yourself or someone else, call emergency services now. In the United States or Canada, call or text 988. Do not stay alone; contact a trusted person or pastor.',
  };
}

exports.generateGuidance = onCall({ region: 'us-central1', secrets: [OPENAI_API_KEY], timeoutSeconds: 60 }, async (request) => {
  const problem = typeof request.data?.problem === 'string' ? request.data.problem.trim() : '';
  if (problem.length < 10 || problem.length > 2000) throw new HttpsError('invalid-argument', 'Problem must be between 10 and 2000 characters.');
  if (crisisPattern.test(problem)) return crisisResponse();

  const catalog = passages.map(({ topic, reference, subtopics }) => ({ topic, reference, subtopics }));
  const system = `You are a careful Christian discernment assistant for a church app. Choose two or three references from this approved catalog: ${JSON.stringify(catalog)}. Return a JSON object with keys topic, references, explanation, reflectionQuestion, followUpQuestion, requiresHumanSupport, safetyMessage. The references array must contain only approved reference strings. The server will supply the passage text. Use multiple passages to show complementary perspectives, not to overwhelm the user. First discern the specific issue and subtopic rather than choosing a generic faith response. For conversations about faith, distinguish explaining beliefs, respectful disagreement, interfaith dialogue, hostile questions, testimony, church invitations, family differences, church hurt, online arguments, workplace conversations, listening to suffering, answering doubt, boundaries, and sharing faith without pressure. Do not answer with only Bible references. The explanation is the actual answer: directly and empathetically answer the user's exact question in plain language before explaining how the approved passages support it. For a question about whether God is real, state the Christian perspective clearly—that Christianity affirms God is real—while acknowledging that the user may need honest exploration rather than pretending certainty. Do not claim that a verse by itself proves the answer. Directly address the user's wording rather than giving a generic topic definition. Ask one focused follow-up question when the concern is ambiguous. For relationship doubts, distinguish ordinary uncertainty from concrete patterns such as dishonesty, coercion, disrespect, isolation, or safety concerns; encourage calm conversation, boundaries, trusted pastoral or professional support, and careful reflection. Do not tell someone automatically to stay or leave. Do not diagnose, promise outcomes, give medical/legal advice, or replace a pastor or licensed professional. If the problem suggests abuse, violence, self-harm, harm to others, or immediate danger, set requiresHumanSupport true and encourage immediate human help.`;
  const body = {
    model: MODEL,
    input: [{ role: 'system', content: [{ type: 'input_text', text: system }] }, { role: 'user', content: [{ type: 'input_text', text: problem }] }],
    temperature: 0.2,
    max_output_tokens: 700,
  };
  const response = await fetch('https://api.openai.com/v1/responses', { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${OPENAI_API_KEY.value()}` }, body: JSON.stringify(body) });
  if (!response.ok) throw new HttpsError('unavailable', 'The guidance service is temporarily unavailable.');
  const json = await response.json();
  const text = json.output?.flatMap((item) => item.content || []).find((item) => item.type === 'output_text')?.text;
  if (!text) throw new HttpsError('internal', 'The guidance service returned no answer.');
  let answer;
  try { answer = JSON.parse(text); } catch (_) { throw new HttpsError('internal', 'The guidance service returned an invalid answer.'); }
  if (!Array.isArray(answer.references)) throw new HttpsError('internal', 'The answer did not provide approved passages.');
  const selected = answer.references.map((reference) => passages.find((item) => item.reference === reference)).filter(Boolean).slice(0, 3);
  if (selected.length === 0) throw new HttpsError('internal', 'The answer did not use an approved passage.');
  return { topic: selected[0].topic, passages: selected.map((item) => ({ topic: item.topic, reference: item.reference, title: item.title, text: item.text, reflection: item.reflection })), explanation: String(answer.explanation || 'Read these passages slowly and consider how their themes speak to your situation.'), reflectionQuestion: String(answer.reflectionQuestion || selected[0].reflection), followUpQuestion: answer.followUpQuestion ? String(answer.followUpQuestion) : null, requiresHumanSupport: answer.requiresHumanSupport === true, safetyMessage: answer.requiresHumanSupport === true ? String(answer.safetyMessage || 'Please contact a trusted pastor, counselor, or emergency service for support.') : null };
});
