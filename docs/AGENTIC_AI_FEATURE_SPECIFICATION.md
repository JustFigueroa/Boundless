# Agentic Bible Guidance Feature Specification

## Purpose

Boundless Connect will provide a Bible Guidance feature that helps a visitor describe a personal concern and receive two or three church-approved passages for prayer and reflection. The feature is agentic because it performs a controlled multi-step workflow: it classifies safety, selects complementary passages through a retrieval tool, asks an LLM to draft an explanation, validates the draft against policy and the approved catalog, and either returns the result or escalates to human support.

The feature is not an autonomous pastor and must not diagnose, promise outcomes, replace professional care, or make decisions outside this bounded workflow.

The approved catalog covers anxiety, grief, fear, loneliness, forgiveness, anger, purpose, hope, relationships, marriage, friendship, breakup, betrayal, family, conflict, temptation, addiction and recovery, financial hardship, unemployment, job and career, car and transportation, housing, school and exams, burnout, identity, health, parenting, caregiving, spiritual doubt, decisions, justice and legal trouble, waiting and uncertainty, patience, gratitude, shame, sleep and rest, travel and safety, change and moving, explaining faith, respectful disagreement, interfaith conversation, hostile questions, testimony, church invitations, family faith conversations, faith differences in relationships, difficult faith questions, listening to pain, church hurt, conversation boundaries, online discussions, encouraging believers, responding to doubt, non-coercive faith sharing, faith at work, and children’s faith questions. The catalog can grow through pastoral review without changing the app workflow.

## Source documents supplied to the LLM and design process

The feature design is based on the repository's current implementation and these project sources:

- `README.md` for project purpose, setup, and supported modes.
- `lib/main.dart` for demo versus Firebase-connected startup.
- `lib/src/models/content.dart` for the existing content model.
- `lib/src/screens/content_pages.dart`, `forms.dart`, and `settings_page.dart` for existing navigation, forms, and staff access patterns.
- `lib/src/services/repository.dart` for demo persistence and Firestore submission behavior.
- `lib/src/services/actions.dart` for safe external links and calendar actions.
- `firestore.rules` for authentication, custom claims, validation, and pastoral/staff access.
- `docs/FIREBASE_SCHEMA.md` for collections, privacy, claims, and operational boundaries.
- `docs/IMPLEMENTATION_STATUS.md` for current verification limits.
- `pubspec.yaml` for the Flutter and Firebase dependency baseline.

## What makes the feature agentic

The LLM is not allowed to answer directly from an unconstrained prompt. An orchestration function owns the task, calls bounded tools, checks their results, and chooses the next action.

| Agent step | Tool or rule | Output |
|---|---|---|
| 1. Receive request | Input validator | Normalized problem or rejection |
| 2. Safety triage | Crisis and high-risk classifier | Safe response or human escalation |
| 3. Retrieve | Approved passage catalog | Candidate passage references |
| 4. Draft | LLM prompt with catalog context | Explanation and reflection question |
| 5. Evaluate | Schema, reference, length, and policy checks | Approved or rejected draft |
| 6. Respond | Flutter guidance screen | Passage, explanation, and next step |
| 7. Escalate | Human-support policy | Pastor, counselor, crisis, or emergency guidance |

The agent has a goal, tools, bounded state, an evaluation step, and an escalation branch. It does not have unrestricted access to Firestore, user accounts, or external websites.

## UML use case diagram

The following PlantUML source can be rendered as a formal UML use case diagram.

```plantuml
@startuml
left to right direction
actor Visitor
actor "Pastor or counselor" as Human
actor "LLM service" as LLM
rectangle "Boundless Guidance Agent" {
  usecase "Submit personal concern" as Submit
  usecase "Triage safety" as Triage
  usecase "Retrieve approved passages" as Retrieve
  usecase "Generate reflection guidance" as Generate
  usecase "Evaluate and return guidance" as Evaluate
  usecase "Escalate to human support" as Escalate
}
Visitor --> Submit
Visitor --> Evaluate
Submit ..> Triage : <<include>>
Triage ..> Retrieve : <<include>>
Retrieve ..> Generate : <<include>>
Generate ..> Evaluate : <<include>>
Triage ..> Escalate : <<extend>>
Human --> Escalate
LLM --> Generate
@enduml
```

```mermaid
flowchart LR
    Visitor((Visitor))
    Pastor((Pastor or counselor))
    LLM((LLM service))
    Catalog[(Approved passage catalog)]
    Firebase[(Firebase Function)]

    Visitor --> UC1[Describe concern]
    Visitor --> UC2[Receive passage guidance]
    Visitor --> UC3[Request human support]
    UC1 --> Firebase
    Firebase --> LLM
    Firebase --> Catalog
    Firebase --> UC4[Perform safety triage]
    Firebase --> UC5[Evaluate response]
    UC3 --> Pastor
    UC4 --> UC3
```

### Use cases

| ID | Use case | Primary actor | Result |
|---|---|---|---|
| UC-AI-01 | Submit a personal concern | Visitor | A validated, non-empty concern is sent to the guidance workflow with consent. |
| UC-AI-02 | Triage safety | Guidance agent | The request is categorized as routine or requiring human support. |
| UC-AI-03 | Retrieve approved passages | Guidance agent | Two or three complementary passages are selected from the church-approved catalog. |
| UC-AI-04 | Generate reflection guidance | LLM service | A short explanation and reflection question are drafted. |
| UC-AI-05 | Evaluate and return guidance | Guidance agent | Only a schema-valid, approved response reaches the visitor. |
| UC-AI-06 | Escalate to human support | Visitor, pastor, counselor | High-risk concerns receive an explicit human-support path. |

## UML activity diagram

The following PlantUML source can be rendered as a formal UML activity diagram.

```plantuml
@startuml
start
:Visitor enters concern;
:Validate input and consent;
if (Valid?) then (no)
  :Show validation message;
  stop
else (yes)
  :Run safety triage;
endif
if (High risk?) then (yes)
  :Return human-support guidance;
  :Offer pastor, counselor, or emergency support;
  stop
else (no)
  :Retrieve two or three approved passages;
  :Ask LLM for explanation and reflection question;
endif
if (Schema, reference, and policy checks pass?) then (yes)
  :Display passage and reflection question;
else (no)
  :Retry once or use safe catalog fallback;
endif
stop
@enduml
```

```mermaid
flowchart TD
    A[Visitor enters concern] --> B{Valid input and consent?}
    B -- No --> C[Show validation message]
    B -- Yes --> D[Run safety triage]
    D --> E{High risk?}
    E -- Yes --> F[Return crisis or human-support guidance]
    E -- No --> G[Retrieve two or three approved passages]
    G --> H[Ask LLM for explanation and reflection question]
    H --> I{Schema and policy checks pass?}
    I -- No --> J[Retry once or use safe catalog fallback]
    J --> I
    I -- Yes --> K[Return passage and guidance]
    F --> L[Offer trusted pastor, counselor, or emergency support]
    K --> M[Visitor reflects or requests human support]
```

## Technical design and architecture

```mermaid
flowchart TB
    UI[Flutter GuidancePage] --> REPO[GuidanceRepository]
    REPO --> DEMO[DemoGuidanceRepository]
    REPO --> CALL[Firebase callable function]
    CALL --> TRIAGE[Safety triage]
    TRIAGE --> RETRIEVE[Approved passage retrieval]
    RETRIEVE --> MODEL[LLM generation]
    MODEL --> EVAL[Schema and policy evaluator]
    EVAL --> RESPONSE[Structured GuidanceResponse]
    RESPONSE --> UI
```

### Components

- `lib/src/models/guidance.dart` defines `BiblePassage` and `GuidanceResponse`.
- `lib/src/services/guidance_repository.dart` provides the interface, demo fallback, Firebase callable integration, and keyword fallback behavior.
- `lib/src/screens/guidance_page.dart` provides the user interface, consent checkbox, loading state, errors, passage card, reflection question, and safety disclaimer.
- `functions/index.js` owns the server-side orchestration, input limits, crisis gate, LLM call, approved-reference validation, and response shaping.
- `functions/passages.js` is the server-side approved passage catalog. The server controls the returned passage text instead of trusting model-generated quotations.
- `docs/LLM_GUIDANCE_SETUP.md` contains deployment, secret management, translation, and safety setup.

### Data and privacy boundaries

The guidance request is not written to Firestore by the feature. The API key is stored as a Firebase Secret and is never placed in Flutter code. The app asks for explicit consent before sending the problem to the connected service. The church should configure production log retention so sensitive text is not retained unnecessarily.

### Failure behavior

- Demo mode returns two or three catalog passages without contacting an external model.
- Invalid input is rejected on the device and function.
- A crisis pattern returns human-support guidance without calling the model.
- A model response with an unapproved reference is rejected.
- A malformed or unavailable model response returns a safe retry message.
- If model generation remains unavailable, the production workflow should use a server-side approved fallback rather than exposing an error as pastoral advice.

## Security and ethics requirements

1. Keep the LLM key in Firebase Secret Manager.
2. Do not allow the client to select arbitrary URLs, tools, or Firestore collections.
3. Allow only references from the approved catalog.
4. Review crisis, abuse, violence, and medical escalation language with church leadership.
5. Use a Bible translation that the project is licensed to display.
6. Do not present the output as a diagnosis, prophecy, guaranteed answer, or replacement for a pastor or clinician.
7. Log operational metrics without storing the user's original problem whenever possible.
