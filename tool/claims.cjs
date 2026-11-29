const {initializeApp,applicationDefault}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
const [projectId,uid,role]=process.argv.slice(2);
if(!projectId||!uid||!['staff','pastoral'].includes(role)) throw new Error('Usage: npm run claims -- PROJECT_ID USER_UID staff|pastoral');
initializeApp({credential:applicationDefault(),projectId});
(async()=>{const auth=getAuth();const user=await auth.getUser(uid);await auth.setCustomUserClaims(uid,{...user.customClaims,[role]:true});console.log('Role granted to the selected UID. Sign in again to refresh claims.');})().catch(e=>{console.error(e.message);process.exitCode=1;});
