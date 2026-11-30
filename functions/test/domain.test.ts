import {test} from 'node:test';
import assert from 'node:assert/strict';
import {activeHolds, BookingSettings, dateKey, generateSlots, makeToken, matchesSecretCode, referenceFor, requireCapacity, settingsFrom, timeSlotToken, tokenHash, validDate, validateDay} from '../src/domain.js';
export const settings: BookingSettings={timezone:'Asia/Kolkata',openingTime:'07:00',closingTime:'19:00',slotDurationMinutes:30,bookingWindowDays:7,
  allowSameDayBooking:true,maxVisitorsPerBooking:3,defaultSlotCapacity:3,bookingEnabled:true,reminderEnabled:true,reminderMinutes:60,arrivalMinutes:10,
  environment:'development',locationUrl:'',contactPhone:''};
test('7 AM to 7 PM produces exactly 24 complete periods',()=>{
  const slots=generateSlots('2030-01-10',settings); assert.equal(slots.length,24); assert.equal(slots[0].startTime,'07:00'); assert.equal(slots.at(-1)!.endTime,'19:00');
  slots.forEach(s=>assert.equal(s.endAt-s.startAt,30*60_000));
  assert.equal(new Set(slots.map(s=>s.slotId)).size,24);
});
test('India midnight and booking window are independent of server locale',()=>{
  const now=Date.parse('2030-01-09T19:00Z');assert.equal(dateKey(now),'2030-01-10');
  assert.doesNotThrow(()=>validateDay('2030-01-16',settings,now));assert.throws(()=>validateDay('2030-01-17',settings,now));
  assert.throws(()=>validateDay('2030-01-10',{...settings,allowSameDayBooking:false},now));assert.throws(()=>validDate('2030-02-30'));
});
test('expired holds cannot consume capacity',()=>{
  const s=generateSlots('2030-01-10',settings)[0], now=s.startAt-60_000;
  const holds={a:{userId:'a',visitorCount:3,expiresAt:now}};
  assert.deepEqual(activeHolds(holds,now),{});assert.doesNotThrow(()=>requireCapacity(s,holds,3,now));
  assert.throws(()=>requireCapacity(s,{a:{...holds.a,expiresAt:now+1}},1,now));
});
test('blocked, past, and overcapacity bookings fail',()=>{
  const s=generateSlots('2030-01-10',settings)[0];
  assert.throws(()=>requireCapacity({...s,blocked:true},{},1,s.startAt-1000));
  assert.throws(()=>requireCapacity(s,{},1,s.startAt));assert.throws(()=>requireCapacity(s,{},4,s.startAt-1000));
});
test('configuration rejects partial periods and unsafe links',()=>{
  assert.throws(()=>settingsFrom({...settings,closingTime:'19:10'}));assert.throws(()=>settingsFrom({...settings,defaultSlotCapacity:0}));
  assert.throws(()=>settingsFrom({...settings,locationUrl:'javascript:alert(1)'}));
});
test('references and QR tokens are independent cryptographic values',()=>{
  const refs=new Set(Array.from({length:1000},()=>referenceFor('2030-01-10')));assert.equal(refs.size,1000);
  const token=makeToken();assert.equal(token.length,43);assert.equal(tokenHash(token).length,64);assert.notEqual(token,makeToken());
  assert.match([...refs][0],/^KT-20300110-[A-F0-9]{12}$/);
});

test('12-minute configuration produces 60 complete contiguous slots',()=>{
  const config=settingsFrom({...settings,slotDurationMinutes:12});
  const slots=generateSlots('2030-01-10',config);
  assert.equal(slots.length,60);
  assert.equal(slots[0].startTime,'07:00');
  assert.equal(slots.at(-1)!.endTime,'19:00');
  slots.forEach((slot,index)=>{
    assert.equal(slot.endAt-slot.startAt,12*60_000);
    if(index>0) assert.equal(slot.startAt,slots[index-1].endAt);
  });
  assert.equal(new Set(slots.map(slot=>slot.slotId)).size,60);
});
test('slot duration rejects values outside 10 to 120 and fractional minutes',()=>{
  for(const duration of [0,5,9,121,12.5]) {
    assert.throws(()=>settingsFrom({...settings,slotDurationMinutes:duration}));
  }
});

test('10-minute minimum produces 72 slots over 7 AM to 7 PM',()=>{
  const slots=generateSlots('2030-01-10',settingsFrom({...settings,slotDurationMinutes:10}));
  assert.equal(slots.length,72);
  assert.equal(slots[0].startTime,'07:00');
  assert.equal(slots.at(-1)!.endTime,'19:00');
});

test('date hours apply only to the chosen date and reset restores defaults',()=>{
  const c={...settings,dateHours:{'2030-01-16':{openingTime:'08:00',closingTime:'17:00'}}};
  const slots=generateSlots('2030-01-16',c);
  assert.equal(slots.length,18);assert.equal(slots[0].startTime,'08:00');assert.equal(slots.at(-1)!.endTime,'17:00');
  assert.equal(generateSlots('2030-01-17',c).length,24);
  assert.equal(generateSlots('2030-01-16',{...c,dateHours:{}}).length,24);
});
test('date hours reject reversed, malformed and incomplete slot periods',()=>{
  for(const hours of [{openingTime:'17:00',closingTime:'08:00'},{openingTime:'8 AM',closingTime:'17:00'},{openingTime:'08:00',closingTime:'17:01'}])
    assert.throws(()=>generateSlots('2030-01-16',{...settings,dateHours:{'2030-01-16':hours}}));
  const slots=generateSlots('2030-01-16',{...settings,slotDurationMinutes:12,dateHours:{'2030-01-16':{openingTime:'08:00',closingTime:'17:00'}}});
  assert.equal(slots.length,45);assert.equal(slots.at(-1)!.endTime,'17:00');
});


test('12-minute time tokens follow the schedule, not confirmation order',()=>{
  const c={...settings,openingTime:'09:00',closingTime:'20:00',slotDurationMinutes:12};
  const slots=generateSlots('2030-01-10',c);
  assert.equal(timeSlotToken(slots[2],c),3);
  assert.equal(timeSlotToken(slots[0],c),1);
  assert.equal(timeSlotToken(slots[1],c),2);
  assert.equal(timeSlotToken({...slots[2],blocked:true,occupancy:3} as typeof slots[number],c),3);
  assert.equal(timeSlotToken(slots.at(-1)!,c),55);
  assert.throws(()=>timeSlotToken({...slots[2],endTime:'09:48'},c));
});
test('a date-specific opening time starts token numbering at one',()=>{
  const c={...settings,openingTime:'09:00',closingTime:'20:00',slotDurationMinutes:12,
    dateHours:{'2030-01-11':{openingTime:'10:00',closingTime:'20:00'}}};
  const custom=generateSlots('2030-01-11',c), standard=generateSlots('2030-01-10',c);
  assert.equal(custom[0].startTime,'10:00');assert.equal(timeSlotToken(custom[0],c),1);
  assert.equal(timeSlotToken(custom[2],c),3);assert.equal(timeSlotToken(standard[5],c),6);
});
test('confirmation code matching trims whitespace, ignores case, and defaults disabled in settings',()=>{
  assert.equal(settingsFrom({...settings}).requireConfirmationCode,false);
  assert.equal(settingsFrom({...settings,requireConfirmationCode:true}).requireConfirmationCode,true);
  assert.throws(()=>settingsFrom({...settings,requireConfirmationCode:'yes' as unknown as boolean}));
  assert.equal(matchesSecretCode('KEEKOT2026',' keekot2026 '),true);
  assert.equal(matchesSecretCode('KEEKOT2026','WRONG'),false);
});

