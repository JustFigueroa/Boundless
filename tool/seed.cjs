// Uses Application Default Credentials supplied by the project owner locally.
const {initializeApp,applicationDefault}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const content=require('../assets/content.json');
const projectId=process.argv[2];
if(!projectId) throw new Error('Usage: npm run seed -- YOUR_FIREBASE_PROJECT_ID');
initializeApp({credential:applicationDefault(),projectId});
// Demo events are never published into the real project.
getFirestore().doc('content/app').create({...content,events:[]}).then(()=>console.log('Published initial church content; review privacy notice before release.')).catch(e=>{console.error(e.message);process.exitCode=1;});
