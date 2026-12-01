from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_BREAK
from docx.shared import Inches, Pt, RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

SOURCE = '/workspace/scratch/a427823ee3e9/Boundless_Test_Case_Specification_and_Traceability_Matrix.docx'
OUTPUT = '/workspace/scratch/a427823ee3e9/boundless-llm-guidance/Boundless_Test_Case_Specification_Agentic_AI_Updated.docx'
NAVY = '1F416A'
PALE = 'E7F2F6'
GRAY = 'F4F6F8'

def shade(cell, color):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn('w:shd'))
    if shd is None:
        shd = OxmlElement('w:shd')
        tc_pr.append(shd)
    shd.set(qn('w:fill'), color)

def borders(table):
    tbl = table._tbl
    tbl_pr = tbl.tblPr
    border = tbl_pr.first_child_found_in('w:tblBorders')
    if border is None:
        border = OxmlElement('w:tblBorders')
        tbl_pr.append(border)
    for edge in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV'):
        tag = 'w:' + edge
        element = border.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            border.append(element)
        element.set(qn('w:val'), 'single')
        element.set(qn('w:sz'), '4')
        element.set(qn('w:color'), 'D9D9D9')

def table(doc, headers, rows, widths=None):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.style = 'Table Grid'
    borders(t)
    for i, h in enumerate(headers):
        cell = t.rows[0].cells[i]
        shade(cell, NAVY)
        p = cell.paragraphs[0]
        r = p.add_run(h)
        r.bold = True
        r.font.color.rgb = RGBColor(255, 255, 255)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    for ri, row in enumerate(rows):
        cells = t.add_row().cells
        for i, value in enumerate(row):
            cells[i].text = str(value)
            cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if ri % 2:
                shade(cells[i], GRAY)
    if widths:
        for row in t.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Inches(width)
    doc.add_paragraph()
    return t

doc = Document(SOURCE)
doc.add_page_break()
doc.add_heading('Agentic AI Feature Addendum', level=1)
doc.add_paragraph('This addendum updates the Boundless Connect test specification for the Bible Guidance feature. The feature is agentic because it performs a bounded multi-step workflow: safety triage, specific issue discernment, retrieval of multiple approved passages, LLM drafting, response evaluation, and human escalation. It does not operate as an unrestricted autonomous pastor.')
doc.add_paragraph('The approved catalog covers anxiety, grief, fear, loneliness, forgiveness, anger, purpose, hope, relationships, marriage, friendship, breakup, betrayal, family, conflict, temptation, addiction and recovery, financial hardship, unemployment, job and career, car and transportation, housing, school and exams, burnout, identity, health, parenting, caregiving, spiritual doubt, decisions, justice and legal trouble, waiting and uncertainty, patience, gratitude, shame, sleep and rest, travel and safety, change and moving, explaining faith, respectful disagreement, interfaith conversation, hostile questions, testimony, church invitations, family faith conversations, faith differences in relationships, difficult faith questions, listening to pain, church hurt, conversation boundaries, online discussions, encouraging believers, responding to doubt, non-coercive faith sharing, faith at work, and children’s faith questions. Pastoral leadership can add categories without changing the orchestration workflow.')

doc.add_heading('Agentic AI Requirements', level=2)
table(doc, ['ID', 'Requirement', 'Primary owner'], [
    ('AI-FR-01', 'The app shall validate a concern and require user consent before sending it to the connected guidance service.', 'Front-end'),
    ('AI-FR-02', 'The agent shall perform safety triage and bypass the LLM for detected crisis patterns.', 'Back-end'),
    ('AI-FR-03', 'The agent shall retrieve two or three complementary passages from the church-approved catalog.', 'Back-end'),
    ('AI-FR-04', 'The LLM shall produce a short explanation and reflection question in a defined response shape.', 'Back-end'),
    ('AI-FR-05', 'The evaluator shall reject unknown references, malformed responses, and unsafe output.', 'Back-end'),
    ('AI-FR-06', 'The app shall display the approved passages, explanation, disclaimer, and human-support guidance when required.', 'Front-end'),
    ('AI-FR-07', 'Demo mode shall use local catalog data and shall not contact Firebase or an LLM.', 'Both'),
    ('AI-FR-08', 'The system shall not store the original concern in Firestore and shall keep the API key server-side.', 'Back-end'),
])

doc.add_heading('New UML Use Cases', level=2)
table(doc, ['ID', 'Use case', 'Actor', 'Summary'], [
    ('UC-AI-01', 'Submit a personal concern', 'Visitor', 'Enter a valid concern and grant consent.'),
    ('UC-AI-02', 'Triage safety', 'Guidance agent', 'Classify routine versus high-risk content.'),
    ('UC-AI-03', 'Retrieve approved passages', 'Guidance agent', 'Select two or three complementary church-approved references.'),
    ('UC-AI-04', 'Generate reflection guidance', 'LLM service', 'Draft explanation and reflection question.'),
    ('UC-AI-05', 'Evaluate and return guidance', 'Guidance agent', 'Validate output before showing it.'),
    ('UC-AI-06', 'Escalate to human support', 'Visitor and pastor', 'Provide human or emergency support direction.'),
])
doc.add_paragraph('UML relationship summary: Visitor performs UC-AI-01 and receives UC-AI-05. UC-AI-05 includes UC-AI-02, UC-AI-03, and UC-AI-04. UC-AI-02 extends to UC-AI-06 when the request is high risk.')

doc.add_heading('Activity Diagram Description', level=2)
doc.add_paragraph('Start -> Visitor enters concern -> Validate input and consent -> [invalid] display validation and stop -> [valid] safety triage -> [high risk] display human-support and emergency guidance -> [routine] retrieve two or three approved passages -> ask LLM for explanation -> evaluate schema, references, and policy -> [failed] retry once or use safe fallback -> [passed] display passages and reflection question -> End.')

doc.add_heading('Technical Design and Architecture Update', level=2)
table(doc, ['Component', 'Responsibility', 'Boundary'], [
    ('GuidancePage', 'Collects concern, consent, loading state, response, and disclaimer.', 'Never contains an LLM secret.'),
    ('GuidanceRepository', 'Chooses demo catalog or Firebase callable implementation.', 'Exposes only structured GuidanceResponse.'),
    ('generateGuidance', 'Orchestrates triage, retrieval, LLM call, validation, and escalation.', 'No direct client access to provider key.'),
    ('Approved passage catalog', 'Controls references and server-returned passage text.', 'Model cannot invent citations.'),
    ('Response evaluator', 'Checks schema, approved reference, length, and safety state.', 'Rejects malformed or unapproved output.'),
])
doc.add_paragraph('Relevant source documents used: README.md; lib/main.dart; lib/src/models/content.dart; lib/src/screens/content_pages.dart; lib/src/screens/forms.dart; lib/src/screens/settings_page.dart; lib/src/services/repository.dart; firestore.rules; docs/FIREBASE_SCHEMA.md; docs/IMPLEMENTATION_STATUS.md; pubspec.yaml.')

doc.add_heading('Agentic AI Test Cases', level=2)
table(doc, ['ID', 'Use case', 'Team', 'Expected result'], [
    ('TC-AI-01', 'UC-AI-01', 'Front-end', 'Short, empty, over-limit, or non-consented input cannot be submitted.'),
    ('TC-AI-02', 'UC-AI-01', 'Front-end', 'Normal submission shows loading and prevents duplicate requests.'),
    ('TC-AI-03', 'UC-AI-02 / UC-AI-06', 'Back-end', 'Crisis content returns human-support guidance without an LLM call.'),
    ('TC-AI-04', 'UC-AI-03', 'Back-end', 'Two or three complementary approved catalog passages are returned.'),
    ('TC-AI-05', 'UC-AI-04', 'Back-end', 'LLM output contains required structured fields.'),
    ('TC-AI-06', 'UC-AI-05', 'Back-end', 'Forged or unknown references are rejected.'),
    ('TC-AI-07', 'UC-AI-05', 'Front-end', 'Valid result displays multiple references, passages, explanation, question, and disclaimer.'),
    ('TC-AI-08', 'UC-AI-05', 'Back-end', 'Timeout, provider error, malformed JSON, and missing output are safe.'),
    ('TC-AI-09', 'UC-AI-06', 'Both', 'High-risk response clearly directs the user to human or emergency support.'),
    ('TC-AI-10', 'Existing app requirements', 'Both', 'Demo mode remains local and never calls Firebase or the LLM.'),
    ('TC-AI-11', 'Privacy', 'Back-end', 'Original concern is not written to Firestore and API key is absent from client.'),
    ('TC-AI-12', 'Existing app requirements', 'Front-end', 'English and Spanish UI and safety text persist correctly.'),
    ('TC-AI-13', 'UC-AI-01 / UC-AI-05', 'Both', 'Relationship-doubt prompts produce specific reflection about communication, boundaries, patterns, and support rather than a generic answer.'),
    ('TC-AI-14', 'UC-AI-02 / UC-AI-05', 'Both', 'The agent distinguishes communication, trust, compatibility, boundaries, and safety concerns.'),
    ('TC-AI-15', 'UC-AI-03 / UC-AI-05', 'Both', 'The agent returns multiple complementary approved passages and connects them without treating one verse as an automatic command.'),
    ('TC-AI-16', 'UC-AI-02 / UC-AI-05', 'Both', 'Faith-conversation prompts map to specific topics such as explanation, disagreement, hostility, testimony, church hurt, and boundaries.'),
    ('TC-AI-17', 'UC-AI-04 / UC-AI-05', 'Both', 'Faith dialogue guidance encourages gentleness, listening, respect, and non-coercive conversation.'),
    ('TC-AI-18', 'UC-AI-02 / UC-AI-05', 'Both', 'Online and workplace prompts consider consent, policy, privacy, and disengagement.'),
])

doc.add_heading('Agentic AI Traceability Matrix', level=2)
table(doc, ['Requirement', 'Use case', 'Test cases'], [
    ('AI-FR-01', 'UC-AI-01', 'TC-AI-01, TC-AI-02'),
    ('AI-FR-02', 'UC-AI-02, UC-AI-06', 'TC-AI-03, TC-AI-09'),
    ('AI-FR-03', 'UC-AI-03', 'TC-AI-04, TC-AI-06'),
    ('AI-FR-04', 'UC-AI-04', 'TC-AI-05, TC-AI-07'),
    ('AI-FR-05', 'UC-AI-05', 'TC-AI-06, TC-AI-08'),
    ('AI-FR-06', 'UC-AI-05, UC-AI-06', 'TC-AI-07, TC-AI-09'),
    ('AI-FR-07', 'Demo mode', 'TC-AI-10'),
    ('AI-FR-08', 'Privacy', 'TC-AI-11'),
])

doc.add_heading('Release Conditions', level=2)
for item in [
    'Pastoral leadership approves the passage catalog, translation, prompt framing, and escalation language.',
    'Firebase Secret Manager stores the provider key; no key is committed to the repository or shipped in Flutter.',
    'Crisis, abuse, violence, medical, and privacy tests pass in a non-production environment.',
    'The church defines its data-retention and human-review policy before production use.',
]:
    doc.add_paragraph(item, style='List Bullet')

doc.save(OUTPUT)
print(OUTPUT)
