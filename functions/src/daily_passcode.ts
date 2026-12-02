import {randomBytes, scrypt, timingSafeEqual} from 'node:crypto';
import {promisify} from 'node:util';
import {FieldValue, Firestore, Transaction} from 'firebase-admin/firestore';
import {Actor} from './booking_identity.js';
import {addDays, dateKey, DomainError, makeToken, midnight, textValue} from './domain.js';

const derive = promisify(scrypt);
const path = 'bookingAccess/current';

export async function setDailyPasscode(db: Firestore, actor: Actor, input: unknown, clock: () => number) {
  if (!actor.admin) throw new DomainError('permission-denied', 'Administrator access is required.');
  const code = textValue(input, 4, 32, 'booking passcode');
  const salt = randomBytes(16).toString('hex');
  const hash = (await derive(code.toLowerCase(), salt, 32) as Buffer).toString('hex');
  const day = dateKey(clock());
  await db.doc(path).set({day, displayCode: code, salt, hash, token: makeToken(), updatedBy: actor.uid, updatedAt: FieldValue.serverTimestamp()});
  return {day};
}

export async function getDailyPasscode(db: Firestore, actor: Actor, clock: () => number) {
  if (!actor.admin) throw new DomainError('permission-denied', 'Administrator access is required.');
  const pass = (await db.doc(path).get()).data();
  const now = clock();
  if (!pass || pass.day !== dateKey(now)) return {current: null};
  // Records saved before readback was available contain only the verification hash.
  return {current: {
    passcode: typeof pass.displayCode === 'string' ? pass.displayCode : null,
    validForMs: midnight(addDays(pass.day, 1)) - now,
  }};
}

export async function verifyDailyPasscode(db: Firestore, input: unknown, clock: () => number) {
  const pass = (await db.doc(path).get()).data();
  const now = clock();
  if (!pass || pass.day !== dateKey(now)) {
    throw new DomainError('failed-precondition', 'The administrator has not set today’s booking passcode yet.');
  }
  const code = textValue(input, 4, 32, 'booking passcode').toLowerCase();
  const actual = await derive(code, pass.salt, 32) as Buffer;
  if (!timingSafeEqual(actual, Buffer.from(pass.hash, 'hex'))) {
    throw new DomainError('permission-denied', 'Incorrect booking passcode. Please try again.');
  }
  return {token: pass.token as string, validForMs: midnight(addDays(pass.day, 1)) - now};
}

// Read in the reservation transaction so rotation cannot race a hold or confirmation.
export async function requireBookingAccess(db: Firestore, tx: Transaction, actor: Actor, token: unknown, now: number) {
  if (actor.admin || actor.khadim) return;
  const pass = (await tx.get(db.doc(path))).data();
  if (!pass || pass.day !== dateKey(now) || typeof token !== 'string' || pass.token !== token) {
    throw new DomainError('permission-denied', 'Please enter today’s booking passcode again.');
  }
}
