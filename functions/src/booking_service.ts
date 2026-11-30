import {noticeData} from './notifications.js';
import {readTokenSequence, writeLegacyTokens} from './visitor_tokens.js';
import {Actor, assertCanBook, bookingIdentity} from './booking_identity.js';
import {Firestore, FieldValue, Timestamp, Transaction} from 'firebase-admin/firestore';
import {activeHolds, addDays, BookingSettings, dateKey, DomainError, generateSlots, HoldMap, integer, makeToken, maskPhone, matchesSecretCode, publicSlot, referenceFor, requireCapacity, settingsFrom, Slot, textValue, timeSlotToken, tokenHash, validDate, validateDay} from './domain.js';

export type {Actor} from './booking_identity.js';
export class BookingService {
  constructor(readonly db: Firestore, readonly clock = () => Date.now()) {}
  private async dailyBookings(tx: Transaction, actor: Actor, day: string, phone: string) {
    const ref = this.db.doc(`phoneDailyBookings/${tokenHash(phone)}_${day}`);
    const saved = await tx.get(ref);
    let count = saved.data()?.count as number | undefined;
    if (count === undefined) {
      // Count the visitor across creators, including cancellations. Old masked-only
      // records can only be attributed to a verified self-booking account.
      const previous = await tx.get(this.db.collection('bookings').where('visitorPhone', '==', phone));
      count = previous.docs.filter(d => d.data().visitDate === day).length;
      if (!actor.admin && !actor.khadim) {
        const legacy = await tx.get(this.db.collection('bookings').where('userId', '==', actor.uid));
        count += legacy.docs.filter(d => !d.data().visitorPhone && d.data().visitDate === day).length;
      }
    }
    if (!actor.admin && count >= 2) throw new DomainError('failed-precondition', 'You can make a maximum of 2 bookings per phone number per visit date. Cancelled bookings also count toward this limit.');
    return {ref, count};
  }
  async availability(day: string) {
    validDate(day); const now = this.clock();
    const c = settingsFrom((await this.db.doc('settings/booking').get()).data());
    validateDay(day, c, now);
    const [slots, states, closure] = await Promise.all([
      this.db.collection('visitSlots').where('visitDate', '==', day).get(),
      this.db.collection('slotState').where('visitDate', '==', day).get(), this.db.doc(`closures/${day}`).get()]);
    const byId = new Map<string, Slot>(slots.docs.map(d => [d.id, d.data() as Slot]));
    const state = new Map<string, HoldMap>(states.docs.map(d => [d.id, (d.data().holds || {}) as HoldMap]));
    return {serverNow: now, closed: closure.data()?.closed === true, reason: closure.data()?.reason || '',
      slots: generateSlots(day, c).map(s => publicSlot(byId.get(s.slotId) || s, state.get(s.slotId) || {}, now, closure.data()))};
  }
  async createHold(actor: Actor, input: {visitDate: string; slotId: string; visitorCount: number; requestId: string}) {
    assertCanBook(actor);
    validDate(input.visitDate); const holdId = textValue(input.requestId, 20, 100, 'request ID');
    if (!/^[\w-]+$/.test(holdId)) throw new DomainError('invalid-argument', 'Invalid request ID.');
    const holdRef = this.db.doc(`slotHolds/${actor.uid}_${holdId}`), uidRef = this.db.doc(`activeUserHolds/${actor.uid}`);
    return this.db.runTransaction(async tx => {
      const now = this.clock();
      const [config, existing, uidHold] = await tx.getAll(this.db.doc('settings/booking'), holdRef, uidRef);
      const c = settingsFrom(config.data()); validateDay(input.visitDate, c, now);
      integer(input.visitorCount, 1, c.maxVisitorsPerBooking, 'Visitor count');
      if (existing.exists && existing.data()?.status === 'active' && existing.data()!.expiresAt > now) {
        const h=existing.data()!;
        if (h.slotId !== input.slotId || h.visitorCount !== input.visitorCount) throw new DomainError('failed-precondition', 'Request already used for another selection.');
        return {...h, holdId: holdRef.id, serverNow: now};
      }
      if (existing.exists) throw new DomainError('failed-precondition', 'This hold has expired. Select your slot again.');
      if (uidHold.exists && uidHold.data()!.expiresAt > now) throw new DomainError('failed-precondition', 'You already have a held slot. Continue or release it first.');
      // Staff enter visitor details after selecting a slot; enforce their visitor's
      // daily limit atomically at confirmation, never against the staff number.
      if (!actor.admin && !actor.khadim) await this.dailyBookings(tx, actor, input.visitDate, actor.phone);
      const base = generateSlots(input.visitDate, c).find(s => s.slotId === input.slotId);
      if (!base) throw new DomainError('invalid-argument', 'Choose a valid slot.');
      const slotRef = this.db.doc(`visitSlots/${base.slotId}`), stateRef = this.db.doc(`slotState/${base.slotId}`);
      const [slotDoc, stateDoc, closure] = await tx.getAll(slotRef, stateRef, this.db.doc(`closures/${input.visitDate}`));
      if (closure.data()?.closed) throw new DomainError('failed-precondition', 'This day is closed for visits.');
      const slot = slotDoc.exists ? slotDoc.data() as Slot : base;
      const holds = activeHolds(stateDoc.data()?.holds || {}, now);
      requireCapacity(slot, holds, input.visitorCount, now);
      const expiresAt = now + 5*60_000;
      holds[holdRef.id] = {userId: actor.uid, visitorCount: input.visitorCount, expiresAt};
      const hold = {holdId: holdRef.id, userId: actor.uid, slotId: slot.slotId, visitDate: input.visitDate,
        visitorCount: input.visitorCount, expiresAt, status: 'active', startTime: slot.startTime, endTime: slot.endTime};
      tx.set(slotRef, slot);
      tx.set(stateRef, {visitDate: input.visitDate, holds});
      tx.create(holdRef, {...hold, createdAt: FieldValue.serverTimestamp(), purgeAt: Timestamp.fromMillis(expiresAt + 86_400_000)});
      tx.set(uidRef, {holdId: holdRef.id, expiresAt});
      if (!c.scheduleLockedUntil || c.scheduleLockedUntil < input.visitDate) tx.update(config.ref, {scheduleLockedUntil: input.visitDate});
      return {...hold, serverNow: now};
    });
  }
  async releaseHold(actor: Actor, holdId: string) {
    const ref = this.db.doc(`slotHolds/${textValue(holdId, 1, 240, 'hold ID')}`);
    await this.db.runTransaction(async tx => {
      const h=await tx.get(ref); if (!h.exists) return;
      const d=h.data()!; if (d.userId !== actor.uid) throw new DomainError('permission-denied', 'This hold belongs to another visitor.');
      if(d.status !== 'active') return;
      const sr=this.db.doc(`slotState/${d.slotId}`), ur=this.db.doc(`activeUserHolds/${actor.uid}`);
      const [state, user]=await tx.getAll(sr,ur);
      const holds=activeHolds(state.data()?.holds || {},this.clock()); delete holds[holdId];
      tx.set(sr,{visitDate:d.visitDate,holds}); tx.update(ref,{status:'released'});
      if(user.data()?.holdId===holdId)tx.delete(ur);
    }); return {released:true};
  }
  async createBooking(actor: Actor, holdId: string, visitorName: string, visitorAddress?: string, visitorPhone?: unknown, confirmationCode?: unknown) {
    const identity = bookingIdentity(actor, visitorPhone);
    textValue(holdId,1,240,'hold ID'); visitorName=textValue(visitorName,2,100,'visitor name');
    const address=visitorAddress === undefined ? '' : textValue(visitorAddress,5,500,'visitor address');
    const holdRef=this.db.doc(`slotHolds/${holdId}`), bookingRef=this.db.collection('bookings').doc();
    const qrToken=makeToken();
    return this.db.runTransaction(async tx=>{
      const now=this.clock();
      const [h, config, codeDoc]=await tx.getAll(holdRef,this.db.doc('settings/booking'),this.db.doc('settings/confirmationCode'));
      if(!h.exists || h.data()!.userId!==actor.uid) throw new DomainError('not-found','Your hold was not found.');
      const hold=h.data()!;
      if(hold.status==='converted') return {bookingId:hold.bookingId}; // Lost response retries cannot consume twice.
      if(hold.status!=='active' || hold.expiresAt<=now) throw new DomainError('failed-precondition','Your hold has expired. Please choose your slot again.');
      const c=settingsFrom(config.data()); validateDay(hold.visitDate,c,now);
      if (c.requireConfirmationCode && !actor.admin && !actor.khadim) {
        const expected = typeof codeDoc.data()?.code === 'string' ? codeDoc.data()!.code.trim() : '';
        if (!expected) throw new DomainError('failed-precondition', 'Booking confirmation code is not configured by an administrator.');
        const provided = typeof confirmationCode === 'string' ? confirmationCode.trim() : '';
        if (!provided) throw new DomainError('invalid-argument', 'Enter the confirmation code from the administrator.');
        if (!matchesSecretCode(expected, provided)) throw new DomainError('permission-denied', 'Invalid confirmation code. Please get the current code from the administrator.');
      }
      integer(hold.visitorCount,1,c.maxVisitorsPerBooking,'Visitor count');
      const slotRef=this.db.doc(`visitSlots/${hold.slotId}`), stateRef=this.db.doc(`slotState/${hold.slotId}`), userRef=this.db.doc(`activeUserHolds/${actor.uid}`);
      const [s,state,closure,user]=await tx.getAll(slotRef,stateRef,this.db.doc(`closures/${hold.visitDate}`),userRef);
      if(!s.exists || closure.data()?.closed) throw new DomainError('failed-precondition','This slot is currently closed.');
      const slot=s.data() as Slot, holds=activeHolds(state.data()?.holds || {},now);
      if(!holds[holdId]) throw new DomainError('failed-precondition','Your hold has expired.');
      delete holds[holdId]; requireCapacity(slot,holds,hold.visitorCount,now);
      const daily=await this.dailyBookings(tx,actor,slot.visitDate,identity.visitorPhone);
      const tokenStart=timeSlotToken(slot,c), tokenEnd=tokenStart;
      const tokenScheme='time-slot-v1';
      const bookingReference=referenceFor(hold.visitDate);
      const passViewToken=makeToken();
      // userId remains the access owner/creator; an entered phone never grants
      // ownership to a different Firebase account.
      const booking={bookingId:bookingRef.id,bookingReference,userId:actor.uid,...identity,visitorName,visitorAddress:address,phoneNumberMasked:maskPhone(identity.visitorPhone),
        visitDate:slot.visitDate,slotId:slot.slotId,startTime:slot.startTime,endTime:slot.endTime,startAt:slot.startAt,endAt:slot.endAt,
        timezone:c.timezone,visitorCount:hold.visitorCount,tokenStart,tokenEnd,tokenScheme,status:'confirmed',qrToken,qrTokenHash:tokenHash(qrToken),
        passViewToken,
        reminderAt:slot.startAt-c.reminderMinutes*60_000,reminderQueued:false,createdAt:FieldValue.serverTimestamp(),updatedAt:FieldValue.serverTimestamp()};
      tx.set(daily.ref,{count:daily.count+1,visitDate:slot.visitDate,updatedAt:FieldValue.serverTimestamp()});
      tx.create(bookingRef,booking);
      tx.create(this.db.doc(`publicPasses/${passViewToken}`),{
        bookingId:bookingRef.id,bookingReference,visitorName,visitorAddress:address,visitorPhone:identity.visitorPhone,
        visitDate:slot.visitDate,slotId:slot.slotId,startTime:slot.startTime,endTime:slot.endTime,startAt:slot.startAt,endAt:slot.endAt,
        timezone:c.timezone,visitorCount:hold.visitorCount,tokenStart,tokenEnd,tokenScheme,status:'confirmed',qrToken,passViewToken,
        bookedByUid:identity.bookedByUid,bookedByRole:identity.bookedByRole,bookedByName:identity.bookedByName,bookingSource:identity.bookingSource,
        createdAt:FieldValue.serverTimestamp()
      });
      tx.create(this.db.doc(`notifications/${bookingRef.id}_confirmed`),noticeData(bookingRef.id,'confirmed',booking));
      tx.create(this.db.doc(`passTokens/${tokenHash(qrToken)}`),{bookingId:bookingRef.id});
      tx.update(slotRef,{occupancy:slot.occupancy+hold.visitorCount});
      tx.set(stateRef,{visitDate:slot.visitDate,holds});
      tx.update(holdRef,{status:'converted',bookingId:bookingRef.id});
      if(user.data()?.holdId===holdId)tx.delete(userRef);
      return {bookingId:bookingRef.id};
    });
  }
  async ensureBookingTokens(actor: Actor, bookingId: string) {
    return this.db.runTransaction(async tx=>{
      const booking=await tx.get(this.db.doc(`bookings/${bookingId}`));
      if(!booking.exists)throw new DomainError('not-found','Booking not found.');
      const b=booking.data()!;
      if(b.userId!==actor.uid && !actor.admin && !actor.gate && b.assignment?.khadimId!==actor.uid)throw new DomainError('permission-denied','You cannot access this booking.');
      if(b.tokenStart != null && b.tokenEnd != null)return {tokenStart:b.tokenStart,tokenEnd:b.tokenEnd};
      const sequence=await readTokenSequence(this.db,tx,b.slotId);
      const assigned=sequence.assignments.find(a=>a.ref.id===bookingId);
      if(!assigned)throw new DomainError('failed-precondition','Token sequence needs administrator review.');
      writeLegacyTokens(tx,sequence.assignments);
      tx.set(sequence.counter,{nextToken:sequence.nextToken});
      return {tokenStart:assigned.tokenStart,tokenEnd:assigned.tokenEnd};
    });
  }
  async cancelBooking(actor: Actor, bookingId: string, reason: string) {
    textValue(bookingId,1,100,'booking ID'); reason=textValue(reason || 'Changed plans',1,200,'reason');
    return this.db.runTransaction(async tx=>{
      const ref=this.db.doc(`bookings/${bookingId}`), booking=await tx.get(ref);
      if(!booking.exists)throw new DomainError('not-found','Booking not found.');
      const b=booking.data()!;
      if(b.userId!==actor.uid && !actor.admin)throw new DomainError('permission-denied','You cannot cancel this booking.');
      if(b.status==='cancelled')return {cancelled:true};
      if(b.status!=='confirmed' || (!actor.admin && !actor.permissions?.includes('bookings') && b.startAt<=this.clock()))throw new DomainError('failed-precondition','This booking is no longer eligible for cancellation.');
      const sr=this.db.doc(`visitSlots/${b.slotId}`), slot=await tx.get(sr);
      if(!slot.exists || slot.data()!.occupancy<b.visitorCount)throw new DomainError('failed-precondition','Capacity needs administrator review.');
      tx.update(sr,{occupancy:slot.data()!.occupancy-b.visitorCount});
      if(b.passViewToken)tx.update(this.db.doc(`publicPasses/${b.passViewToken}`),{status:'cancelled'});
      tx.update(ref,{...(b.assignment?.khadimId?{assignment:{...b.assignment,status:'cancelled',revision:(b.assignment.revision ?? 0)+1}}:{}),status:'cancelled',cancelledAt:FieldValue.serverTimestamp(),cancellationReason:reason,updatedAt:FieldValue.serverTimestamp()});
      if(b.assignment?.khadimId)tx.create(this.db.collection('assignmentHistory').doc(),{actor:actor.uid,action:'bookingCancelled',bookingId,at:FieldValue.serverTimestamp()});
      if(actor.admin || actor.permissions?.includes('bookings'))tx.create(this.db.collection('auditLog').doc(),{actor:actor.uid,action:'cancelBooking',bookingId,at:FieldValue.serverTimestamp()});
      return {cancelled:true};
    });
  }
  async validatePass(actor: Actor, qrToken: string, checkIn: boolean) {
    if(!actor.admin && !actor.gate)throw new DomainError('permission-denied','Entry staff access is required.');
    if(typeof qrToken!=='string' || !/^[A-Za-z0-9_-]{43}$/.test(qrToken))return {valid:false,reason:'invalid_pass'};
    const tokenDocument=await this.db.doc(`passTokens/${tokenHash(qrToken)}`).get();
    if(!tokenDocument.exists)return {valid:false,reason:'invalid_pass'};
    await this.ensureBookingTokens(actor,tokenDocument.data()!.bookingId);
    return this.db.runTransaction(async tx=>{
      const p=await tx.get(this.db.doc(`passTokens/${tokenHash(qrToken)}`)); if(!p.exists)return {valid:false,reason:'invalid_pass'};
      const [booking,config]=await tx.getAll(this.db.doc(`bookings/${p.data()!.bookingId}`),this.db.doc('settings/booking'));
      if(!booking.exists)return {valid:false,reason:'invalid_pass'};
      const b=booking.data()!, c=settingsFrom(config.data()), now=this.clock();
      const reason=b.status==='completed'?'already_used':b.status==='cancelled'?'cancelled':b.status!=='confirmed'?'invalid_pass':now<b.startAt-c.arrivalMinutes*60_000?'too_early':now>=b.endAt?'expired':null;
      const valid=reason===null;
      if(valid && checkIn){
        tx.update(booking.ref,{status:'completed',checkedInBy:actor.uid,checkedInAt:FieldValue.serverTimestamp(),updatedAt:FieldValue.serverTimestamp()});
        tx.create(this.db.collection('auditLog').doc(),{actor:actor.uid,action:'checkIn',bookingId:booking.id,at:FieldValue.serverTimestamp()});
      }
      return {valid,reason,bookingReference:b.bookingReference,visitDate:b.visitDate,timeSlot:`${b.startTime}–${b.endTime}`,visitorCount:b.visitorCount,tokenStart:b.tokenStart ?? null,tokenEnd:b.tokenEnd ?? null,status:valid && checkIn?'completed':b.status};
    });
  }
  async cleanupExpiredHolds() {
    const now=this.clock(); const expired=await this.db.collection('slotHolds').where('status','==','active').where('expiresAt','<=',now).limit(400).get();
    for(const h of expired.docs) await this.db.runTransaction(async tx=>{
      const fresh=await tx.get(h.ref); const d=fresh.data(); if(!d || d.status!=='active' || d.expiresAt>this.clock())return;
      const sr=this.db.doc(`slotState/${d.slotId}`), ur=this.db.doc(`activeUserHolds/${d.userId}`);
      const [s,u]=await tx.getAll(sr,ur);
      tx.set(sr,{visitDate:d.visitDate,holds:activeHolds(s.data()?.holds || {},this.clock())}); tx.update(h.ref,{status:'expired'});
      if(u.data()?.holdId===h.id)tx.delete(ur);
    }); return expired.size;
  }
  async adminUpdateSlots(actor: Actor, input: {visitDate: string; startTime?: string; endTime?: string; blocked: boolean; reason: string; capacity?: number; wholeDay?: boolean}) {
    if(!actor.admin && !actor.permissions?.includes('slots'))throw new DomainError('permission-denied','Administrator access is required.');
    validDate(input.visitDate); const reason=textValue(input.reason || 'Administrative closure',1,200,'block reason');
    if(typeof input.blocked!=='boolean')throw new DomainError('invalid-argument','Choose open or blocked.');
    return this.db.runTransaction(async tx=>{
      const config=await tx.get(this.db.doc('settings/booking')), c=settingsFrom(config.data()), now=this.clock();
      if(input.visitDate<dateKey(now) || input.visitDate>addDays(dateKey(now),30))throw new DomainError('invalid-argument','Choose a date within 30 days.');
      const all=generateSlots(input.visitDate,c);
      const selected=input.wholeDay?all:all.filter(s=>s.startTime>=String(input.startTime) && s.endTime<=String(input.endTime));
      if(!selected.length)throw new DomainError('invalid-argument','Select at least one whole slot.');
      if(input.capacity!==undefined)integer(input.capacity,1,500,'Capacity');
      const refs=selected.flatMap(s=>[this.db.doc(`visitSlots/${s.slotId}`),this.db.doc(`slotState/${s.slotId}`)]);
      const docs=await tx.getAll(...refs);
      selected.forEach((base,i)=>{
        const s=docs[i*2].exists?docs[i*2].data() as Slot:base;
        const holds=activeHolds(docs[i*2+1].data()?.holds || {},now);
        if(input.capacity!==undefined && input.capacity<s.occupancy+Object.values(holds).reduce((n,h)=>n+h.visitorCount,0))throw new DomainError('failed-precondition','Capacity cannot be lower than booked and held visitors.');
        tx.set(refs[i*2],{...s,blocked:input.blocked,blockReason:input.blocked?reason:'',capacity:input.capacity ?? s.capacity});
      });
      if(input.wholeDay)tx.set(this.db.doc(`closures/${input.visitDate}`),{visitDate:input.visitDate,closed:input.blocked,reason:input.blocked?reason:''});
      tx.update(config.ref,{scheduleLockedUntil:c.scheduleLockedUntil && c.scheduleLockedUntil>input.visitDate?c.scheduleLockedUntil:input.visitDate});
      tx.create(this.db.collection('auditLog').doc(),{actor:actor.uid,action:'updateSlots',visitDate:input.visitDate,slotCount:selected.length,at:FieldValue.serverTimestamp()});
      return {updated:selected.length};
    });
  }
  async adminSetDateHours(actor: Actor, input: {visitDate: string; openingTime?: string; closingTime?: string; reset?: boolean}) {
    if(!actor.admin && !actor.permissions?.includes('slots'))throw new DomainError('permission-denied','Administrator access is required.');
    validDate(input.visitDate);
    return this.db.runTransaction(async tx=>{
      const config=await tx.get(this.db.doc('settings/booking')), c=settingsFrom(config.data()), now=this.clock();
      if(input.visitDate<dateKey(now) || input.visitDate>addDays(dateKey(now),30))
        throw new DomainError('invalid-argument','Choose a date within 30 days.');
      const dateHours=Object.fromEntries(Object.entries(c.dateHours || {}).filter(([day])=>day>=dateKey(now)));
      if(input.reset===true)delete dateHours[input.visitDate];
      else dateHours[input.visitDate]={openingTime:input.openingTime!,closingTime:input.closingTime!};
      const next=generateSlots(input.visitDate,{...c,dateHours}), byId=new Map(next.map(s=>[s.slotId,s]));
      const [slots,states]=await Promise.all([
        tx.get(this.db.collection('visitSlots').where('visitDate','==',input.visitDate)),
        tx.get(this.db.collection('slotState').where('visitDate','==',input.visitDate))]);
      const holds=new Map(states.docs.map(d=>[d.id,activeHolds(d.data().holds || {},now)]));
      const obsolete=slots.docs.filter(d=>{
        const s=d.data() as Slot, replacement=byId.get(d.id);
        return !replacement || replacement.endTime!==s.endTime;
      });
      for(const d of obsolete)if(d.data().occupancy>0 || Object.keys(holds.get(d.id) || {}).length)
        throw new DomainError('failed-precondition','These hours affect confirmed visitors or active holds. Cancel affected bookings or wait for holds to expire first.');
      for(const d of obsolete)tx.delete(d.ref);
      tx.update(config.ref,{dateHours,updatedAt:FieldValue.serverTimestamp()});
      tx.create(this.db.collection('auditLog').doc(),{actor:actor.uid,action:'setDateHours',visitDate:input.visitDate,reset:input.reset===true,at:FieldValue.serverTimestamp()});
      return {updated:true};
    });
  }
  async adminUpdateSettings(actor: Actor, input: BookingSettings & {confirmationCode?: unknown}) {
    if(!actor.admin && !actor.permissions?.includes('settings'))throw new DomainError('permission-denied','Administrator access is required.');
    const c=settingsFrom(input);
    let nextCode: string | undefined;
    if (input.confirmationCode !== undefined) {
      if (typeof input.confirmationCode !== 'string') throw new DomainError('invalid-argument', 'Confirmation code must be text.');
      const raw = input.confirmationCode.trim();
      if (raw.length > 0) {
        if (raw.length < 4 || raw.length > 32) throw new DomainError('invalid-argument', 'Confirmation code must be 4 to 32 characters.');
        nextCode = raw;
      } else if (c.requireConfirmationCode) {
        throw new DomainError('invalid-argument', 'Enter a confirmation code when admin code verification is enabled.');
      }
    }
    const keys: (keyof BookingSettings)[]=['timezone','openingTime','closingTime','slotDurationMinutes','bookingWindowDays','allowSameDayBooking','maxVisitorsPerBooking','defaultSlotCapacity','reminderEnabled','reminderMinutes','bookingEnabled','locationUrl','contactPhone','arrivalMinutes','requireConfirmationCode'];
    return this.db.runTransaction(async tx=>{
      const ref=this.db.doc('settings/booking'), codeRef=this.db.doc('settings/confirmationCode');
      const [prev, existingCodeDoc]=await tx.getAll(ref, codeRef);
      const p=prev.data();
      if (c.requireConfirmationCode && nextCode === undefined) {
        const existing = typeof existingCodeDoc.data()?.code === 'string' ? existingCodeDoc.data()!.code.trim() : '';
        if (!existing) throw new DomainError('invalid-argument', 'Enter a confirmation code when admin code verification is enabled.');
      }
      const now=this.clock(), today=dateKey(now);
      const dateHours=Object.fromEntries(Object.entries(p?.dateHours || {}).filter(([day])=>day>=today));
      const next=settingsFrom({...c,dateHours});
      if(p && ['openingTime','closingTime','slotDurationMinutes','timezone'].some(k=>p[k]!==c[k as keyof BookingSettings])) {
        // A historical lock date does not imply a booking still exists. Check the
        // actual slots inside this transaction so concurrent holds remain safe.
        const slots=await tx.get(this.db.collection('visitSlots').where('visitDate','>=',today));
        const states=await tx.get(this.db.collection('slotState').where('visitDate','>=',today));
        const holds=new Map(states.docs.map(d=>[d.id,activeHolds(d.data().holds || {},now)]));
        const schedules=new Map<string,Map<string,Slot>>();
        const obsolete=slots.docs.filter(d=>{
          const slot=d.data() as Slot;
          if(!schedules.has(slot.visitDate))schedules.set(slot.visitDate,new Map(generateSlots(slot.visitDate,next).map(s=>[s.slotId,s])));
          const replacement=schedules.get(slot.visitDate)!.get(d.id);
          return !replacement || replacement.endAt!==slot.endAt;
        });
        for(const d of obsolete) {
          const slot=d.data() as Slot;
          if(slot.occupancy>0 || Object.keys(holds.get(d.id) || {}).length)
            throw new DomainError('failed-precondition',`Cannot change these hours or duration: ${slot.visitDate} at ${slot.startTime} has confirmed visitors or an active reservation. Keep that slot unchanged, cancel the affected booking, or wait for the reservation to expire.`);
          if(slot.blocked)
            throw new DomainError('failed-precondition',`These hours or duration affect a blocked slot on ${slot.visitDate} at ${slot.startTime}. Remove that slot block before changing the schedule.`);
        }
        // Unused old slots must not override newly generated slot durations.
        for(const d of obsolete) {tx.delete(d.ref);tx.delete(this.db.doc(`slotState/${d.id}`));}
      }
      const data=Object.fromEntries(keys.map(k=>[k,c[k]]));
      tx.set(ref,{...data,dateHours,environment:p?.environment || 'production',updatedAt:FieldValue.serverTimestamp()}, {merge:true});
      if (nextCode !== undefined) tx.set(codeRef, {code: nextCode, updatedBy: actor.uid, updatedAt: FieldValue.serverTimestamp()});
      tx.create(this.db.collection('auditLog').doc(),{actor:actor.uid,action:'updateSettings',at:FieldValue.serverTimestamp()}); return {updated:true};
    });
  }
}
