import {pngFixture} from './nikah_fixtures.js';
import {test} from 'node:test';
import assert from 'node:assert/strict';
import {ageAt, cleanPng, discoverable, evaluatePreferences, live, matchProfiles, preferences, validateProfile} from '../src/nikah_domain.js';

const now = new Date('2026-11-16T00:00:00Z');
export const input = (gender = 'Man') => ({publicData: {displayName: 'Fictional visitor', gender, partnerType: gender === 'Man' ? 'Woman' : 'Man', country: 'India', state: 'Kerala', district: 'Thrissur', town: 'Chavakkad', maritalStatus: 'Never married', education: 'Graduate', occupation: 'Teacher', introduction: 'Fictional emulator profile.'}, privateData: {fullName: 'Fictional Private Name', dob: '1998-01-01', phone: '+919999900001', guardianPhone: '+919999900002', guardianName: 'Fictional guardian', consent: true}, preferences: {}});
test('adult boundaries, invalid dates, future dates and stricter eligibility', () => {
  assert.equal(ageAt('2008-11-16', now), 18); assert.equal(ageAt('2008-11-17', now), 17);
  assert.equal(ageAt('2000-02-30', now), -1);
  assert.throws(() => validateProfile({...input(), privateData: {...input().privateData, dob: '2030-01-01'}}, true, 18, now));
  assert.throws(() => validateProfile({...input(), privateData: {...input().privateData, dob: '2008-11-16'}}, true, 21, now));
});
test('drafts preserve incomplete fields but submissions require consent and valid contacts', () => {
  assert.doesNotThrow(() => validateProfile({}, false, 18, now));
  assert.throws(() => validateProfile({}, true, 18, now));
  assert.throws(() => validateProfile({...input(), privateData: {...input().privateData, consent: false}}, true, 18, now));
  assert.throws(() => validateProfile({...input(), privateData: {...input().privateData, phone: '999'}}, true, 18, now));
});
test('discovery is an explicit allowlist without private fields or moderation metadata', () => {
  const profile = {...input(), revision: 1, status: 'approved', active: true, moderationReason: 'private note', ownerId: 'uid'};
  const publicData = discoverable('NK-ONE', profile, input().privateData, now);
  assert.equal(publicData.age, 28);
  for (const field of ['dob', 'phone', 'guardianPhone', 'fullName', 'ownerId', 'moderationReason']) assert.equal(publicData[field], undefined);
});
test('all non-approved, paused, suspended and deleted states are hidden', () => {
  assert.equal(live({status: 'approved', active: true}, {consent: true}), true);
  assert.equal(live({status: 'approved', active: true}, {consent: false}), false);
  assert.equal(live({status: 'approved', active: true}, undefined), false);
  for (const status of ['draft', 'pending', 'rejected', 'suspended']) assert.equal(live({status, active: true}, {consent: true}), false);
  assert.equal(live({status: 'approved', active: false}, {consent: true}), false);
  assert.equal(live({status: 'approved', active: true, deleted: true}, {consent: true}), false);
});
test('no preference is neutral and missing optional values never earn matching reasons', () => {
  assert.deepEqual(evaluatePreferences({}, {}), {eligible: true, reasons: [], score: 0});
  assert.deepEqual(evaluatePreferences({occupation: {value: 'Teacher', mandatory: false}}, {}), {eligible: true, reasons: [], score: 0});
  assert.equal(evaluatePreferences({occupation: {value: 'Teacher', mandatory: true}}, {}).eligible, false);
  assert.deepEqual(preferences({district: {value: '', mandatory: true}}), {});
});
test('mutual mandatory preferences and partner types cannot be relaxed; self is excluded', () => {
  const a = {profileId: 'a', age: 28, gender: 'Man', partnerType: 'Woman'}, b = {profileId: 'b', age: 26, gender: 'Woman', partnerType: 'Man'};
  assert.equal(matchProfiles(a, b, {}, {}).eligible, true);
  assert.equal(matchProfiles(a, b, {}, {age: {value: {min: 30, max: 40}, mandatory: true}}).eligible, false);
  assert.equal(matchProfiles(a, {...b, partnerType: 'Woman'}, {}, {}).eligible, false);
  assert.equal(matchProfiles(a, {...b, profileId: 'a'}, {}, {}).eligible, false);
});
test('optional overlap gives deterministic reasons, never percentages', () => {
  const result = evaluatePreferences({district: {value: 'Thrissur', mandatory: false}, age: {value: {min: 25, max: 30}, mandatory: true}}, {district: 'thrissur', age: 28});
  assert.deepEqual(result, {eligible: true, reasons: ['Within your preferred age range', 'Preferred district'], score: 1});
});
test('preference range and photo payload validation reject malformed input', () => {
  assert.throws(() => preferences({age: {value: {min: 30, max: 20}}}));
  assert.throws(() => cleanPng('not-a-photo')); assert.throws(() => cleanPng('A'.repeat(225000)));
});

test('photo decoder accepts bounded PNG data and removes metadata; CRC damage fails', () => {
  const original = pngFixture(), clean = cleanPng(original.toString('base64'));
  assert.equal(clean.includes(Buffer.from('Private metadata')), false);
  assert.ok(clean.length < original.length);
  const corrupt = Buffer.from(original); corrupt[40] ^= 1;
  assert.throws(() => cleanPng(corrupt.toString('base64')));
});
