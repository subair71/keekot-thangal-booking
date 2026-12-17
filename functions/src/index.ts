import {getDailyPasscode, setDailyPasscode, verifyDailyPasscode} from './daily_passcode.js';
import {NikahService} from './nikah_service.js';
import {AssignmentService} from './assignments.js';
import {enforceAppCheck, policyFor, RequestLimiter, validateRequest} from './request_security.js';
import {getAuth} from 'firebase-admin/auth';
import {randomBytes, scryptSync, timingSafeEqual} from 'node:crypto';
import {initializeApp} from 'firebase-admin/app';
import {getFirestore, FieldValue, AggregateField} from 'firebase-admin/firestore';
import {onCall, HttpsError, CallableRequest} from 'firebase-functions/v2/https';
import {onDocumentCreated, onDocumentWritten} from 'firebase-functions/v2/firestore';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {setGlobalOptions} from 'firebase-functions/v2';
import {logger} from 'firebase-functions';
import {Actor, BookingService} from './booking_service.js';
import {dateKey, DomainError, textValue, tokenHash, validDate} from './domain.js';
import {deliverNotice, queueNotice, reminders} from './notifications.js';

initializeApp(); const db=getFirestore(), service=new BookingService(db);
// One full vCPU with 512 MiB: faster cold starts and handlers than the old
// 256 MiB default, and concurrency lets one warm instance serve many visitors.
setGlobalOptions({region:'asia-south1',maxInstances:20,memory:'512MiB',cpu:1,concurrency:80,timeoutSeconds:60});
// Warm instances kept for the visitor booking path (availability, passcode,
// hold and booking). 0 = scale to zero; set to 1 to remove cold starts there.
const VISITOR_MIN_INSTANCES=0;
const VISITOR_PATH=new Set(['getAvailability','verifyBookingPasscode','getActiveHold','createHold','createBooking']);
const requestLimiter=new RequestLimiter(db);
async function actor(r: CallableRequest, role = 'visitor'): Promise<Actor> {
  if(!r.auth)throw new HttpsError('unauthenticated','Please sign in.');
  const a: Actor={uid:r.auth.uid,phone:String(r.auth.token.phone_number || ''),name:String(r.auth.token.name || ''),admin:r.auth.token.admin===true,gate:r.auth.token.gate===true};
  const staff=await db.doc(`khadims/${a.uid}`).get();
  if(!staff.exists && r.auth.token.khadimVersion!==undefined)throw new HttpsError('permission-denied','Access changed. Please sign in again.');
  if(staff.exists){
    const d=staff.data()!;
    if(!d.enabled || r.auth.token.khadimVersion!==d.version)throw new HttpsError('permission-denied','Access changed. Please sign in again.');
    a.phone=d.phone; a.name=d.name; a.khadim=true; a.permissions=d.permissions; a.admin=false; a.gate=d.permissions.includes('gate');
  }
  if(['bookings','dashboard'].includes(role) && !a.admin)throw new HttpsError('permission-denied','Administrator access required.');
  if(role!=='visitor' && !a.admin && !(role==='gate' && a.gate) && !a.permissions?.includes(role))
    throw new HttpsError('permission-denied','You do not have access to this area.');
  if(role==='visitor'&&!a.phone&&!a.admin&&!a.khadim)throw new HttpsError('failed-precondition','A verified phone number is required.',{publicMessage:'A verified phone number is required.'});
  return a;
}
function callable<T>(operation:string, fn:(r:CallableRequest)=>Promise<T>, options:{readOnly?:boolean}={}) {
  const minInstances=VISITOR_PATH.has(operation)&&VISITOR_MIN_INSTANCES>0?VISITOR_MIN_INSTANCES:undefined;
  return onCall({enforceAppCheck,...(minInstances?{minInstances}:{})},async r=>{
    try{
      validateRequest(r);
      if(options.readOnly){
        // Read-only work has no side effects, so it runs alongside the rate
        // limit check; a refused request still returns only the limit error.
        const [,result]=await Promise.all([requestLimiter.check(r,policyFor(operation)),fn(r)]);
        return result;
      }
      await requestLimiter.check(r,policyFor(operation));
      return await fn(r);
    }catch(e){
      if(e instanceof HttpsError)throw e;
      if(e instanceof DomainError)throw new HttpsError(e.code,e.message,{publicMessage:e.message});
      logger.error('Operation failed',{type:e instanceof Error?e.name:'unknown'});
      throw new HttpsError('internal','We could not complete this request. Please try again.');
    }
  });
}
const id=(x:unknown)=>{const value=textValue(x,1,240,'identifier');if(!/^[\w-]+$/.test(value))throw new DomainError('invalid-argument','Invalid identifier.');return value;};
export const getAvailability=callable('getAvailability',async r=>service.availability(validDate(r.data?.visitDate)),{readOnly:true});
export const getActiveHold=callable('getActiveHold',async r=>{
  const a=await actor(r),now=Date.now(); const current=await db.doc(`activeUserHolds/${a.uid}`).get();
  if(!current.exists || current.data()!.expiresAt<=now)return {hold:null};
  const h=await db.doc(`slotHolds/${current.data()!.holdId}`).get();
  if (!h.exists || h.data()!.status!=='active' || h.data()!.expiresAt<=now) return {hold:null};
  const d=h.data()!; return {hold:{holdId:h.id,slotId:d.slotId,visitDate:d.visitDate,startTime:d.startTime,endTime:d.endTime,visitorCount:d.visitorCount,expiresAt:d.expiresAt,serverNow:now}};
});
export const adminGetBookingPasscode=callable('adminGetBookingPasscode',async r=>
  getDailyPasscode(db,await actor(r,'admin'),Date.now));
export const adminSetBookingPasscode=callable('adminSetBookingPasscode',async r=>
  setDailyPasscode(db,await actor(r,'admin'),r.data?.passcode,Date.now));
export const verifyBookingPasscode=callable('verifyBookingPasscode',async r=>
  verifyDailyPasscode(db,r.data?.passcode,Date.now));
export const createHold=callable('createHold',async r=>service.createHold(await actor(r),r.data));
export const releaseHold=callable('releaseHold',async r=>service.releaseHold(await actor(r),id(r.data?.holdId)));
export const createBooking=callable('createBooking',async r=>service.createBooking(await actor(r),id(r.data?.holdId),r.data?.visitorName,r.data?.visitorAddress,r.data?.visitorPhone,r.data?.bookingToken));
export const ensureBookingTokens=callable('ensureBookingTokens',async r=>service.ensureBookingTokens(await actor(r),id(r.data?.bookingId)));
export const cancelBooking=callable('cancelBooking',async r=>service.cancelBooking(await actor(r),id(r.data?.bookingId),r.data?.reason));
export const validatePass=callable('validatePass',async r=>service.validatePass(await actor(r,'gate'),r.data?.qrToken,r.data?.checkIn===true));
export const adminUpdateSlot=callable('adminUpdateSlot',async r=>service.adminUpdateSlots(await actor(r,'slots'),r.data));
export const adminSetDateHours=callable('adminSetDateHours',async r=>service.adminSetDateHours(await actor(r,'slots'),r.data));
export const adminUpdateSettings=callable('adminUpdateSettings',async r=>{
  const staff=await actor(r,'settings');
  if (r.data?.confirmationCode || r.data?.requireConfirmationCode === true) {
    throw new DomainError('failed-precondition', 'Refresh the app to set today’s booking passcode in Admin Settings.');
  }
  return service.adminUpdateSettings(staff,r.data);
});
export const adminSetBookingStatus=callable('adminSetBookingStatus',async r=>{
  const a=await actor(r,'bookings'), bookingId=id(r.data?.bookingId), status=r.data?.status;
  if(!['completed','noShow'].includes(status))throw new HttpsError('invalid-argument','Choose a valid status.');
  await db.runTransaction(async tx=>{
    const ref=db.doc(`bookings/${bookingId}`), b=await tx.get(ref);
    if(!b.exists)throw new HttpsError('not-found','Booking not found.');
    if(b.data()!.status===status)return;
    if(!['confirmed','expired'].includes(b.data()!.status))throw new HttpsError('failed-precondition','This booking cannot be updated.');
    if(Date.now()<(status==='noShow'?b.data()!.endAt:b.data()!.startAt))throw new HttpsError('failed-precondition',status==='noShow'?'Wait until the visit has ended.':'The visit has not started.');
    tx.update(ref,{status,updatedAt:FieldValue.serverTimestamp()});
    tx.create(db.collection('auditLog').doc(),{actor:a.uid,action:status,bookingId,at:FieldValue.serverTimestamp()});
  });return {updated:true};
});
export const adminDashboard=callable('adminDashboard',async r=>{
  await actor(r,'dashboard'); const today=dateKey(Date.now());
  const day=db.collection('bookings').where('visitDate','==',today), all=db.collection('bookings');
  const [bookings,visitors,upcoming,cancelled,availability]=await Promise.all([
    day.count().get(),day.where('status','in',['confirmed','completed']).aggregate({visitors:AggregateField.sum('visitorCount')}).get(),
    all.where('status','==','confirmed').where('startAt','>',Date.now()).count().get(),day.where('status','==','cancelled').count().get(),
    service.availability(today).catch(()=>null)]);
  return {bookingsToday:bookings.data().count,visitorsToday:visitors.data().visitors,upcoming:upcoming.data().count,cancelled:cancelled.data().count,
    availableSlots:availability?.slots.filter(s=>s.status==='available').length ?? 0,fullSlots:availability?.slots.filter(s=>s.status==='full').length ?? 0};
});
export const registerDevice=callable('registerDevice',async r=>{
  const a=await actor(r),token=textValue(r.data?.token,30,4096,'notification token'), ref=db.doc(`users/${a.uid}/devices/${tokenHash(token)}`);
  await db.runTransaction(async tx=>{
    const devices=await tx.get(db.collection(`users/${a.uid}/devices`).orderBy('updatedAt','asc'));
    if(!devices.docs.some(d=>d.id===ref.id) && devices.size>=10)tx.delete(devices.docs[0].ref);
    tx.set(ref,{token,updatedAt:FieldValue.serverTimestamp()});
  });return {registered:true};
});
export const unregisterDevice=callable('unregisterDevice',async r=>{
  const a=await actor(r),token=textValue(r.data?.token,30,4096,'notification token'); await db.doc(`users/${a.uid}/devices/${tokenHash(token)}`).delete(); return {removed:true};
});
export const sendBookingConfirmation=onDocumentWritten('bookings/{bookingId}',async e=>{
  const after=e.data?.after.data(),before=e.data?.before.data();
  if(after && ['confirmed','cancelled'].includes(after.status) && before?.status!==after.status)
    await queueNotice(db,e.params.bookingId,after.status,after);
});
export const sendPushNotification=onDocumentCreated('notifications/{id}',e=>deliverNotice(db,e.params.id));
export const bookingReminderScheduler=onSchedule('every 1 minutes',()=>reminders(db));
export const cleanupExpiredHolds=onSchedule('every 1 minutes',async()=>{await service.cleanupExpiredHolds();});

export {submitContact} from "./contact.js";

const khadimPermissions=['dashboard','bookings','slots','settings','gate'];
function staffPhone(value: unknown): string {
  let phone=String(value ?? '').replace(/[\s()-]/g,'');
  if(/^\d{10}$/.test(phone))phone='+91'+phone;
  if(!/^\+[1-9]\d{6,14}$/.test(phone))throw new HttpsError('invalid-argument','Enter a phone number with country code.');
  return phone;
}
export const adminSaveKhadim=callable('adminSaveKhadim',async r=>{
  const admin=await actor(r,'admin');
  const uid=r.data?.uid ? id(r.data.uid) : 'khadim_'+randomBytes(16).toString('hex');
  const name=textValue(r.data?.name,1,100,'name'),phone=staffPhone(r.data?.phone);
  const permissions=r.data?.permissions;
  if(!Array.isArray(permissions)||permissions.some(v=>!khadimPermissions.includes(v)))throw new HttpsError('invalid-argument','Choose valid permissions.');
  const password=String(r.data?.password ?? '');
  if(password && !/^\d{6}$/.test(password))throw new HttpsError('invalid-argument','Password must contain exactly six digits.');
  const salt=randomBytes(16).toString('hex');
  const credentials=password?{salt,hash:scryptSync(password,salt,32).toString('hex')}:null;
  await db.runTransaction(async tx=>{
    const ref=db.doc(`khadims/${uid}`),old=await tx.get(ref);
    const phoneRef=db.doc(`khadimPhones/${phone}`),existing=await tx.get(phoneRef);
    if(r.data?.uid && !old.exists)throw new HttpsError('not-found','Khadim not found.');
    if(!old.exists&&!credentials)throw new HttpsError('invalid-argument','A six-digit password is required.');
    if(existing.exists && existing.data()!.uid!==uid)throw new HttpsError('already-exists','This phone number already has a Khadim account.');
    const affected=r.data?.enabled===false?await tx.get(db.collection('bookings').where('assignment.khadimId','==',uid)):null;
    if(affected)for(const b of affected.docs)if(['assigned','inProgress'].includes(b.data().assignment?.status))tx.update(b.ref,{'assignment.conflict':true});
    if(old.exists && old.data()!.phone!==phone)tx.delete(db.doc(`khadimPhones/${old.data()!.phone}`));
    tx.set(phoneRef,{uid});
    tx.set(ref,{name,phone,permissions:[...new Set(permissions)],enabled:r.data?.enabled!==false,version:(old.data()?.version ?? 0)+1,updatedAt:FieldValue.serverTimestamp()});
    if(credentials)tx.set(db.doc(`khadimSecrets/${uid}`),credentials);
    tx.create(db.collection('auditLog').doc(),{actor:admin.uid,action:'saveKhadim',target:uid,at:FieldValue.serverTimestamp()});
  });
  return {uid};
});
export const adminDeleteKhadim=callable('adminDeleteKhadim',async r=>{
  const admin=await actor(r,'admin');
  const uid=id(r.data?.uid);
  const ref=db.doc(`khadims/${uid}`);
  const profile=await ref.get();
  if(!profile.exists)throw new HttpsError('not-found','Khadim account not found.');
  const active=await db.collection('bookings').where('assignment.khadimId','==',uid).get();
  if(active.docs.some(b=>['assigned','inProgress'].includes(b.data().assignment?.status)))
    throw new HttpsError('failed-precondition','Reassign active visits before deleting this Khadim.');
  // Disable the profile first, so new logins cannot succeed during cleanup.
  await ref.update({enabled:false,version:FieldValue.increment(1)});
  await getAuth().revokeRefreshTokens(uid).catch(e=>{
    if(e?.code!=='auth/user-not-found')throw e;
  });
  await getAuth().deleteUser(uid).catch(e=>{
    if(e?.code!=='auth/user-not-found')throw e;
  });
  const batch=db.batch();
  batch.delete(ref);
  batch.delete(db.doc(`khadimPhones/${profile.data()!.phone}`));
  batch.delete(db.doc(`khadimSecrets/${uid}`));
  batch.set(db.collection('auditLog').doc(),{actor:admin.uid,action:'deleteKhadim',target:uid,at:FieldValue.serverTimestamp()});
  await batch.commit();
  return {deleted:true};
});
export const khadimLogin=callable('khadimLogin',async r=>{
  const phone=staffPhone(r.data?.phone),password=String(r.data?.password ?? '');
  const denied=()=>new HttpsError('unauthenticated','Invalid phone number or password.');
  if(!/^\d{6}$/.test(password))throw denied();
  // Both source IP and phone limits apply before the expensive password check.
  const keys=['phone:'+phone,'ip:'+String(r.rawRequest.ip ?? 'unknown')];
  await db.runTransaction(async tx=>{
    const refs=keys.map(k=>db.doc(`khadimLoginLimits/${tokenHash(k)}`));
    const snaps=await Promise.all(refs.map(ref=>tx.get(ref)));
    const now=Date.now();
    for(let i=0;i<refs.length;i++){
      const d=snaps[i].data(),active=d && d.until>now;
      if(active && d.count >= (i===0?5:30))throw new HttpsError('resource-exhausted','Too many attempts. Try again in 15 minutes.');
      tx.set(refs[i],{count:active?d.count+1:1,until:active?d.until:now+15*60*1000});
    }
  });
  const lookup=await db.doc(`khadimPhones/${phone}`).get();
  const uid=lookup.data()?.uid;
  if(!uid)throw denied();
  const [profile,secret]=await Promise.all([db.doc(`khadims/${uid}`).get(),db.doc(`khadimSecrets/${uid}`).get()]);
  const d=profile.data(),c=secret.data();
  if(!d?.enabled||!c||!timingSafeEqual(scryptSync(password,c.salt,32),Buffer.from(c.hash,'hex')))throw denied();
  const token=await getAuth().createCustomToken(uid,{khadimVersion:d.version});
  return {token};
});

const assignments=new AssignmentService(db);
export const assignmentCandidates=callable('assignmentCandidates',async r=>{await actor(r,'admin');return assignments.candidates(id(r.data?.bookingId));});
export const adminAssignKhadim=callable('adminAssignKhadim',async r=>{const a=await actor(r,'admin');return assignments.change(a.uid,id(r.data?.bookingId),r.data?.khadimId?id(r.data.khadimId):null,String(r.data?.reason ?? ''),Number(r.data?.revision ?? 0));});
export const adminSaveKhadimSchedule=callable('adminSaveKhadimSchedule',async r=>{const a=await actor(r,'admin');return assignments.saveSchedule(a.uid,id(r.data?.khadimId),validDate(r.data?.visitDate),r.data);});
async function assignmentStaff(r:CallableRequest){
  const a=await actor(r);const staff=await db.doc(`khadims/${a.uid}`).get();
  if(!staff.exists||!staff.data()!.enabled)throw new HttpsError('permission-denied','Khadim access required.');return a;
}
export const khadimSetAvailability=callable('khadimSetAvailability',async r=>{const a=await assignmentStaff(r);return assignments.saveSchedule(a.uid,a.uid,validDate(r.data?.visitDate),r.data,true);});
export const khadimVisitStatus=callable('khadimVisitStatus',async r=>{const a=await assignmentStaff(r);return assignments.transition(a.uid,id(r.data?.bookingId),String(r.data?.status));});
// Re-read the current document in the transaction: trigger events can arrive out of order.
export const reconcileAssignment=onDocumentWritten('bookings/{bookingId}',async event=>{if(event.data?.after.exists)await assignments.reconcile(event.params.bookingId);});

// Administrator credentials are provisioned with the privileged admin-account script.
// Firestore rules deny all client access to credentials and login counters.
export const adminLogin=callable('adminLogin',async r=>{
  const username=String(r.data?.username ?? '').trim().toLowerCase();
  const password=String(r.data?.password ?? '');
  const denied=()=>new HttpsError('unauthenticated','Invalid username or password.');
  if(!/^[a-z0-9_]{3,64}$/.test(username)||password.length<1||password.length>256)throw denied();
  const keys=['username:'+username,'ip:'+String(r.rawRequest.ip ?? 'unknown')];
  await db.runTransaction(async tx=>{
    const refs=keys.map(k=>db.doc(`adminLoginLimits/${tokenHash(k)}`));
    const snaps=await Promise.all(refs.map(ref=>tx.get(ref)));
    const now=Date.now();
    for(let i=0;i<refs.length;i++){
      const d=snaps[i].data(),active=d && d.until>now;
      if(active && d.count >= (i===0?5:30))throw new HttpsError('resource-exhausted','Too many attempts. Try again in 15 minutes.');
      tx.set(refs[i],{count:active?d.count+1:1,until:active?d.until:now+15*60*1000});
    }
  });
  const secret=(await db.doc(`adminCredentials/${username}`).get()).data();
  const salt=typeof secret?.salt==='string'?secret.salt:'unconfigured-admin';
  const actual=scryptSync(password,salt,32);
  const expected=Buffer.from(typeof secret?.hash==='string'?secret.hash:'00'.repeat(32),'hex');
  if(expected.length!==actual.length||!timingSafeEqual(actual,expected)||!secret?.enabled)throw denied();
  const user=await getAuth().getUser(secret.uid);
  if(user.disabled||user.customClaims?.admin!==true)throw denied();
  return {token:await getAuth().createCustomToken(user.uid,{admin:true})};
});


// Same authenticated project and region as booking; no cross-environment fallback.
const nikahService = new NikahService(db, async uid => {
  const user = await getAuth().getUser(uid);
  if (user.disabled || !user.phoneNumber || user.customClaims?.khadimVersion !== undefined)
    throw new DomainError('failed-precondition', 'Link a verified visitor account.');
});
export const nikah = onCall({enforceAppCheck}, async r => {
  try {
    if (r.data?.operation === 'photoSave') {
      // Separately bounded image transport, with independent decode pixel cap.
      if (enforceAppCheck && !r.app) throw new HttpsError('unauthenticated', 'App verification is required.');
      if (!r.data || typeof r.data !== 'object' || Array.isArray(r.data) || Buffer.byteLength(JSON.stringify(r.data)) > 225000)
        throw new HttpsError('invalid-argument', 'Choose a smaller photo.');
    } else validateRequest(r);
    await requestLimiter.check(r, {scope: 'nikah', authenticated: true, perAccount: 90, perIp: 600, windowMs: 60000});
    const a = await actor(r);
    const current = await getAuth().getUser(a.uid);
    if (current.disabled || (a.admin && current.customClaims?.admin !== true)) throw new HttpsError('permission-denied', 'Account access changed.');
    const revokedAfter = Date.parse(current.tokensValidAfterTime ?? '') / 1000;
    if (Number.isFinite(revokedAfter) && Number(r.auth?.token.auth_time ?? 0) < revokedAfter) throw new HttpsError('unauthenticated', 'Please sign in again.');
    if (!a.admin && !current.phoneNumber) throw new DomainError('failed-precondition', 'A verified visitor account is required.');
    return await nikahService.execute(a, r.data);
  } catch (e) {
    if (e instanceof HttpsError) throw e;
    if (e instanceof DomainError) throw new HttpsError(e.code, e.message, {publicMessage: e.message});
    logger.error('Nikah operation failed', {type: e instanceof Error ? e.name : 'unknown'});
    throw new HttpsError('internal', 'We could not complete this request. Please try again.');
  }
});
