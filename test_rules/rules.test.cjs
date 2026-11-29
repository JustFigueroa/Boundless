const {before,after,test} = require('node:test');
const fs = require('node:fs');
const {initializeTestEnvironment,assertSucceeds,assertFails} = require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,serverTimestamp,collection,getDocs} = require('firebase/firestore');
let env;
const prayer=(uid,isPrivate=true)=>({uid,isPrivate,text:'A sample prayer request.',name:'Sample',language:'en',consent:true,createdAt:serverTimestamp()});
before(async()=>{
  env=await initializeTestEnvironment({projectId:'demo-boundless-connect',firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();
    await setDoc(doc(db,'content/app'),{title:'Church content'});
    await setDoc(doc(db,'prayerRequests/private'),prayer('owner'));
    await setDoc(doc(db,'prayerRequests/shared'),prayer('owner',false));
  });
});
after(async()=>{await env.cleanup();});
const db=(uid,claims={})=>env.authenticatedContext(uid,claims).firestore();
test('public content can be read without sign in',async()=>assertSucceeds(getDoc(doc(env.unauthenticatedContext().firestore(),'content/app'))));
test('anonymous users cannot publish content',async()=>assertFails(setDoc(doc(db('visitor'),'content/app'),{title:'bad'})));
test('staff can publish content',async()=>assertSucceeds(setDoc(doc(db('editor',{staff:true}),'content/app'),{title:'good'})));
test('valid prayer can be submitted',async()=>assertSucceeds(setDoc(doc(db('sender'),'prayerRequests/new'),prayer('sender'))));
test('unauthenticated form rejected',async()=>assertFails(setDoc(doc(env.unauthenticatedContext().firestore(),'prayerRequests/noauth'),prayer('sender'))));
test('forged uid rejected',async()=>assertFails(setDoc(doc(db('visitor'),'prayerRequests/forged'),prayer('other'))));
test('privacy field must be a boolean',async()=>assertFails(setDoc(doc(db('visitor'),'prayerRequests/malformed'),prayer('visitor','false'))));
test('oversized prayer rejected',async()=>assertFails(setDoc(doc(db('visitor'),'prayerRequests/large'),{...prayer('visitor'),text:'a'.repeat(2001)})));
test('staff role cannot be added to a submission',async()=>assertFails(setDoc(doc(db('visitor'),'prayerRequests/claim'),{...prayer('visitor'),staff:true})));
test('no consent rejected',async()=>assertFails(setDoc(doc(db('visitor'),'prayerRequests/noconsent'),{...prayer('visitor'),consent:false})));
test('visitor cannot read private request',async()=>assertFails(getDoc(doc(db('visitor'),'prayerRequests/private'))));
test('content staff cannot read private request',async()=>assertFails(getDoc(doc(db('editor',{staff:true}),'prayerRequests/private'))));
test('pastor can read private request',async()=>assertSucceeds(getDoc(doc(db('pastor',{pastoral:true}),'prayerRequests/private'))));
test('content staff can read shared request',async()=>assertSucceeds(getDoc(doc(db('editor',{staff:true}),'prayerRequests/shared'))));
test('visitor cannot list requests',async()=>assertFails(getDocs(collection(db('visitor'),'prayerRequests'))));
test('owner can repeat exact submission without duplicate',async()=>assertSucceeds(setDoc(doc(db('sender'),'prayerRequests/new'),prayer('sender'),{merge:true})));
test('owner cannot change privacy on retry',async()=>assertFails(updateDoc(doc(db('sender'),'prayerRequests/new'),{isPrivate:false,createdAt:serverTimestamp()})));
test('cannot self-assign staff claim in user document',async()=>assertFails(setDoc(doc(db('visitor'),'users/visitor'),{staff:true})));
test('visit form can be submitted but not read by visitor',async()=>{
  const ref=doc(db('visitor'),'visitRequests/new');
  await assertSucceeds(setDoc(ref,{uid:'visitor',name:'Sample',contact:'sample@example.com',message:'We plan to visit.',language:'en',consent:true,createdAt:serverTimestamp()}));
  await assertFails(getDoc(ref));
});
test('deletion form validates contact and protects reads',async()=>{
  const ref=doc(db('visitor'),'deletionRequests/new');
  await assertSucceeds(setDoc(ref,{uid:'visitor',contact:'sample@example.com',language:'es',consent:true,createdAt:serverTimestamp()}));
  await assertFails(getDoc(ref));
});
