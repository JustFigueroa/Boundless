import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:http/http.dart' as http;
import '../models/guidance.dart';

abstract interface class GuidanceRepository {
  Future<GuidanceResponse> recommend(String problem);
}

class LocalLlmGuidanceRepository implements GuidanceRepository {
  LocalLlmGuidanceRepository({this.endpoint = 'http://127.0.0.1:11434/api/generate', this.model = 'qwen2.5:3b', http.Client? client}) : client = client ?? http.Client();
  final String endpoint, model;
  final http.Client client;

  @override
  Future<GuidanceResponse> recommend(String problem) async {
    if (_crisisPattern.hasMatch(problem)) return _localCrisisResponse();
    final catalog = guidancePassages.map((passage) => {
      'topic': passage.topic,
      'reference': passage.reference,
      'title': passage.title,
      'subtopics': passage.subtopics,
    }).toList();
    final prompt = '''You are a careful Christian discernment assistant for a church app.
Analyze the user's concern semantically; do not rely on exact keywords. Choose two or three references only from the approved catalog below.
Return JSON only with these keys: topic, references, explanation, reflectionQuestion, followUpQuestion, requiresHumanSupport, safetyMessage.
The references array must contain only approved reference strings. Do not invent Bible references or quote Bible text. The app will provide the approved passage text.
Distinguish specific issues such as spiritual doubt, explaining faith, hostile questions, church hurt, respectful disagreement, financial hardship, job uncertainty, car problems, relationships, grief, health, and safety.
Do not answer with only Bible references. The explanation is the actual answer: write a direct, empathetic response to the user's exact question in plain language before explaining how the approved passages support it. For a question about whether God is real, state the Christian perspective clearly—that Christianity affirms God is real—while acknowledging that the user may need honest exploration rather than pretending certainty. Do not claim that a verse by itself proves the answer.
If the concern is ambiguous, ask one focused follow-up question. Do not diagnose, pressure conversion, give medical/legal advice, or replace pastoral/professional support.

Approved catalog:
${jsonEncode(catalog)}

User concern:
$problem''';
    try {
      final response = await client.post(
        Uri.parse(endpoint),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'model': model, 'prompt': prompt, 'stream': false, 'format': 'json'}),
      ).timeout(const Duration(seconds: 90));
      if (response.statusCode < 200 || response.statusCode >= 300) throw const GuidanceException('The local model returned an error. Make sure Ollama is running and the model is installed.');
      final envelope = jsonDecode(response.body) as Map<String, dynamic>;
      final raw = envelope['response'];
      if (raw is! String || raw.trim().isEmpty) throw const FormatException('The local model returned no answer.');
      final answer = jsonDecode(raw) as Map<String, dynamic>;
      final references = answer['references'];
      if (references is! List) throw const FormatException('The local model did not return approved references.');
      BiblePassage? approvedFor(String reference) {
        for (final passage in guidancePassages) {
          if (passage.reference == reference) return passage;
        }
        return null;
      }
      final selected = references.whereType<String>().map(approvedFor).whereType<BiblePassage>().take(3).toList();
      if (selected.isEmpty) throw const FormatException('The local model did not choose an approved passage.');
      String answerText(String key, String fallback) => answer[key] is String && (answer[key] as String).trim().isNotEmpty ? (answer[key] as String).trim() : fallback;
      return GuidanceResponse(topic: selected.first.topic, passages: selected, explanation: answerText('explanation', 'Read these approved passages slowly and consider how their themes speak to your situation.'), reflectionQuestion: answerText('reflectionQuestion', selected.first.reflection), followUpQuestion: answer['followUpQuestion'] is String ? answer['followUpQuestion'] as String : null, requiresHumanSupport: answer['requiresHumanSupport'] == true, safetyMessage: answer['requiresHumanSupport'] == true ? answerText('safetyMessage', 'Please contact a trusted pastor, counselor, or emergency service for support.') : null);
    } on GuidanceException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const GuidanceException('The local model could not be reached. Start Ollama, confirm the model is installed, and check the local URL.');
    }
  }

  GuidanceResponse _localCrisisResponse() {
    final passage = guidancePassages.firstWhere((item) => item.reference == 'Psalm 34:18');
    return GuidanceResponse(topic: 'human support', passages: [passage], explanation: 'You deserve immediate support from a real person. A Bible passage can accompany care, but it should not replace emergency or professional help.', reflectionQuestion: 'Who can you contact right now and ask to stay with you?', requiresHumanSupport: true, safetyMessage: 'If you may hurt yourself or someone else, call emergency services now. In the United States or Canada, call or text 988. Do not stay alone; contact a trusted person or pastor.');
  }
}

final _crisisPattern = RegExp(r'suicid|kill myself|self harm|self-harm|hurt myself|end my life|want to die|overdose|immediate danger', caseSensitive: false);

class DemoGuidanceRepository implements GuidanceRepository {
  const DemoGuidanceRepository();
  @override
  Future<GuidanceResponse> recommend(String problem) async {
    final lower = problem.toLowerCase();
    final rankedTopics = _keywords.entries.map((entry) {
      var score = 0;
      for (final keyword in entry.value) {
        if (lower.contains(keyword)) score += keyword.contains(' ') ? 3 : 1;
      }
      return MapEntry(entry.key, score);
    }).where((entry) => entry.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    final topic = rankedTopics.isEmpty ? 'hope' : rankedTopics.first.key;
    final selected = guidancePassages.where((candidate) => candidate.topic == topic).take(3).toList();
    final passage = selected.first;
    final explanation = passage.topic == 'relationships'
        ? 'Relationship doubts deserve careful discernment rather than a rushed decision. These passages address listening, boundaries, and the qualities of healthy love. Consider whether your concern comes from ordinary uncertainty, a conversation that is needed, a repeated pattern that needs a boundary, or a safety issue that requires trusted human support. The passages offer reflection, not a command to stay or leave.'
        : passage.topic == 'spiritual doubt'
            ? 'If you are asking whether God is real, Christianity answers yes, while also making room for honest questions and seasons of uncertainty. You do not have to pretend to feel certain in order to explore faith sincerely. Consider what evidence, experiences, or disappointments shaped your doubt, then discuss them with a thoughtful pastor, mentor, or trusted Christian who will listen without shaming you. These passages support that process; they are not meant to replace an honest answer or force you into pretending.'
        : 'This device demo uses a church-approved passage catalog. The selected passages are starting points for prayer and reflection, not a diagnosis or professional counseling.';
    return GuidanceResponse(topic: passage.topic, passages: selected, explanation: explanation, reflectionQuestion: passage.reflection, requiresHumanSupport: false);
  }
}

class FirebaseGuidanceRepository implements GuidanceRepository {
  FirebaseGuidanceRepository({FirebaseFunctions? functions}) : functions = functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');
  final FirebaseFunctions functions;
  @override
  Future<GuidanceResponse> recommend(String problem) async {
    try {
      final callable = functions.httpsCallable('generateGuidance', options: HttpsCallableOptions(timeout: const Duration(seconds: 45)));
      final result = await callable.call(<String, dynamic>{'problem': problem});
      if (result.data is! Map) throw const FormatException('Invalid guidance response.');
      return GuidanceResponse.fromJson(Map<String, dynamic>.from(result.data as Map));
    } on FirebaseFunctionsException catch (error) {
      throw GuidanceException(error.message ?? 'Guidance service unavailable.');
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const GuidanceException('Guidance is temporarily unavailable. Please try again or speak with a trusted person.');
    }
  }
}

class GuidanceException implements Exception {
  const GuidanceException(this.message);
  final String message;
  @override
  String toString() => message;
}

const _keywords = <String, List<String>>{
  'car and transportation': ['car broke', 'car problem', 'car repair', 'vehicle', 'mechanic', 'transportation', 'stranded', 'tire', 'accident'],
  'unemployment': ['unemployed', 'unemployment', 'laid off', 'layoff', 'lost my job', 'jobless', 'fired', 'can’t find work', "can't find work"],
  'financial hardship': ['financial', 'finances', 'debt', 'money', 'bills', 'rent', 'mortgage', 'budget', 'broke', 'paycheck', 'poverty'],
  'job and career': ['job', 'career', 'work', 'boss', 'promotion', 'coworker', 'calling', 'interview', 'quit'],
  'housing': ['housing', 'homeless', 'eviction', 'evicted', 'rent', 'mortgage', 'home', 'shelter'],
  'school and exams': ['school', 'exam', 'test', 'college', 'class', 'homework', 'grades', 'professor', 'semester'],
  'burnout': ['burnout', 'burned out', 'exhausted', 'overworked', 'overwhelmed', 'too much responsibility'],
  'breakup': ['breakup', 'broke up', 'heartbreak', 'ex', 'divorce', 'separation'],
  'betrayal': ['betrayal', 'betrayed', 'cheated on', 'lied to me', 'backstabbed', 'lost trust'],
  'marriage': ['marriage', 'married', 'husband', 'wife', 'spouse'],
  'friendship': ['friend', 'friendship', 'best friend'],
  'addiction and recovery': ['addiction', 'addicted', 'relapse', 'recovering', 'sobriety', 'porn', 'drugs', 'drinking', 'alcohol'],
  'justice and legal trouble': ['lawyer', 'legal', 'court', 'lawsuit', 'arrested', 'injustice', 'judge'],
  'caregiving': ['caregiver', 'caring for', 'taking care of', 'nursing home', 'elderly parent'],
  'waiting and uncertainty': ['waiting', 'uncertain', 'uncertainty', 'unknown outcome', 'pending'],
  'sleep and rest': ['sleep', 'insomnia', 'can’t sleep', "can't sleep", 'rest'],
  'travel and safety': ['travel', 'trip', 'flight', 'driving', 'journey', 'safe travels'],
  'change and moving': ['moving', 'relocating', 'new city', 'change', 'transition', 'new beginning'],
  'explaining faith': ['explain my faith', 'explain christianity', 'why i believe', 'reason for my hope', 'defend my faith'],
  'fear of judgment': ['judged for my faith', 'afraid to tell people', 'embarrassed about my faith', 'people think i am weird'],
  'respectful disagreement': ['argue about religion', 'disagree about faith', 'religious debate', 'disagree respectfully'],
  'interfaith conversation': ['atheist', 'muslim', 'jewish', 'buddhist', 'other religion', 'different religion'],
  'hostile questions': ['mocked my faith', 'attacked my faith', 'hostile question', 'made fun of my religion', 'insulted my beliefs'],
  'sharing testimony': ['share my testimony', 'tell my story', 'what god has done', 'testimony'],
  'inviting someone to church': ['invite to church', 'bring someone to church', 'church invitation'],
  'family faith conversations': ['family disagrees with my faith', 'talk to my family about faith', 'parents reject my faith'],
  'faith differences in relationships': ['different faiths', 'interfaith relationship', 'partner is not christian', 'spouse does not believe'],
  'difficult faith questions': ['hard question about god', 'question about christianity', 'confused about doctrine', 'why does christianity'],
  'listening to someone’s pain': ['friend is suffering', 'someone is hurting', 'listen to someone in pain', 'why would god allow'],
  'church hurt conversations': ['church hurt', 'hurt by church', 'church leader hurt me', 'religious trauma', 'hypocritical church'],
  'faith conversation boundaries': ['stop talking about religion', 'religious boundary', 'harassed about faith', 'pressure me about religion'],
  'online faith discussions': ['faith online', 'religion online', 'social media debate', 'arguing online'],
  'encouraging another believer': ['encourage a believer', 'friend losing faith', 'support my christian friend', 'help another believer'],
  'responding to doubt': ['someone doubts god', 'friend doubts faith', 'respond to doubt', 'help someone who doubts'],
  'sharing faith without pressure': ['share faith without pressure', 'convert someone', 'force religion', 'manipulate someone spiritually'],
  'faith at work': ['faith at work', 'religion at work', 'talk to coworkers about god', 'coworker asks about faith'],
  'answering children’s faith questions': ['child asks about god', 'children ask about faith', 'teach my child faith', 'kid asks why god'],
  'anxiety': ['anxious', 'anxiety', 'worry', 'worried', 'stress', 'stressed'],
  'grief': ['grief', 'grieving', 'loss', 'lost', 'mourning', 'death'],
  'fear': ['fear', 'afraid', 'scared', 'frightened'],
  'loneliness': ['alone', 'lonely', 'loneliness', 'isolated'],
  'forgiveness': ['forgive', 'forgiveness', 'guilt', 'resentment'],
  'anger': ['angry', 'anger', 'frustrated', 'frustration'],
  'purpose': ['purpose', 'meaning'],
  'hope': ['hopeless', 'hope', 'discouraged', 'despair'],
  'relationships': ['relationship', 'partner', 'dating', 'boyfriend', 'girlfriend', 'compatibility', 'doubt'],
  'family': ['family', 'parent', 'child', 'mother', 'father', 'sibling'],
  'conflict': ['conflict', 'argument', 'fight', 'disagreement', 'enemy'],
  'temptation': ['tempted', 'temptation', 'habit', 'porn', 'relapse'],
  'finances': ['money'],
  'work and school': ['workplace', 'assignment', 'campus'],
  'identity': ['identity', 'worth', 'self-esteem', 'compare', 'comparison', 'insecure'],
  'health': ['health', 'sick', 'illness', 'diagnosis', 'pain', 'hospital'],
  'parenting': ['parenting', 'raise my child', 'raising children'],
  'spiritual doubt': ['doubt god', 'doubt faith', 'unbelief', 'faith crisis', 'questioning god', 'not sure god is real', 'not sure if god is real', 'is god real', 'does god exist', 'god is real', 'whether god is real', 'losing my faith', 'believing in god', 'how can i believe', 'want to believe'],
  'decisions': ['decision', 'decide', 'choice', 'choose', 'direction'],
  'patience': ['patience', 'impatient', 'waiting', 'wait'],
  'gratitude': ['grateful', 'gratitude', 'thankful', 'thanksgiving'],
  'shame': ['shame', 'condemned', 'unworthy', 'guilty'],
};
