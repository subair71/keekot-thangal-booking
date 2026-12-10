import {createHash} from 'node:crypto';
import {inflateSync} from 'node:zlib';
import {DomainError} from './domain.js';

export type Json = Record<string, any>;
export const statuses = ['draft', 'pending', 'approved', 'rejected', 'suspended'];
export const genders = ['Man', 'Woman', 'Other'];
export const maritalStatuses = ['Never married', 'Divorced', 'Widowed'];
export const preferenceKeys = ['age', 'country', 'state', 'district', 'maritalStatus', 'education', 'occupation'];
export function fail(message: string, code: any = 'invalid-argument'): never { throw new DomainError(code, message); }
export function string(value: unknown, max = 120, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string' || value.trim().length > max || (required && !value.trim())) fail('Please complete the required fields with valid values.');
  return (value as string).trim();
}
export function identifier(value: unknown): string {
  const id = string(value, 100, true);
  if (!/^[A-Za-z0-9_-]+$/.test(id)) fail('Invalid profile identifier.');
  return id;
}
export function ageAt(dob: string, now = new Date()): number {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dob)) return -1;
  const d = new Date(dob + 'T00:00:00Z');
  if (!Number.isFinite(+d) || d.toISOString().slice(0, 10) !== dob) return -1;
  return now.getUTCFullYear() - d.getUTCFullYear() -
    (now.getUTCMonth() < d.getUTCMonth() || (now.getUTCMonth() === d.getUTCMonth() && now.getUTCDate() < d.getUTCDate()) ? 1 : 0);
}
export function preferences(input: Json = {}): Json {
  const out: Json = {};
  for (const key of preferenceKeys) {
    const item = input[key];
    if (!item || item.value === '' || item.value == null) continue;
    if (key === 'age') {
      const min = Number(item.value.min), max = Number(item.value.max);
      if (!Number.isInteger(min) || !Number.isInteger(max) || min < 18 || max > 120 || min > max) fail('Choose a valid partner age range.');
      out[key] = {value: {min, max}, mandatory: item.mandatory === true};
    } else out[key] = {value: string(item.value, 100, true), mandatory: item.mandatory === true};
  }
  return out;
}
export function validateProfile(input: Json, submit: boolean, minimumAge = 18, now = new Date()): {publicData: Json; privateData: Json; preferences: Json} {
  if (!input || typeof input !== 'object') fail('Enter your profile details.');
  const pub = input.publicData ?? {}, priv = input.privateData ?? {};
  const publicData: Json = {}, privateData: Json = {};
  for (const field of ['displayName', 'gender', 'partnerType', 'country', 'state', 'district', 'town', 'maritalStatus', 'education', 'occupation', 'introduction'])
    publicData[field] = string(pub[field], field === 'introduction' ? 1000 : 100, submit);
  for (const field of ['familyIntroduction', 'height']) publicData[field] = string(pub[field], field === 'height' ? 3 : 800);
  if (publicData.height && (!/^\d{2,3}$/.test(publicData.height) || +publicData.height < 80 || +publicData.height > 250)) fail('Enter height in centimetres, between 80 and 250.');
  for (const field of ['gender', 'partnerType']) if (publicData[field] && !genders.includes(publicData[field])) fail('Choose a valid gender and partner type.');
  if (publicData.maritalStatus && !maritalStatuses.includes(publicData.maritalStatus)) fail('Choose a valid marital status.');
  for (const field of ['fullName', 'dob', 'phone', 'guardianName', 'guardianPhone']) privateData[field] = string(priv[field], 120, submit && ['fullName', 'dob', 'phone'].includes(field));
  if (privateData.dob && (ageAt(privateData.dob, now) < Math.max(18, minimumAge) || ageAt(privateData.dob, now) > 120)) fail('This profile does not meet the minimum age requirement.');
  for (const field of ['phone', 'guardianPhone']) if (privateData[field] && !/^\+[1-9]\d{6,14}$/.test(privateData[field])) fail('Enter contact numbers with country code, for example +91.');
  privateData.consent = priv.consent === true;
  if (submit && !privateData.consent) fail('Consent is required before submitting a profile.');
  return {publicData, privateData, preferences: preferences(input.preferences)};
}
export const live = (p: Json | undefined, privateData: Json | undefined) =>
  p?.status === 'approved' && p.active === true && !p.deleted && privateData?.consent === true;
export const pairKey = (a: string, b: string) => createHash('sha256').update([a, b].sort().join(':')).digest('hex');
const reasonLabels: Json = {age: 'Within your preferred age range', country: 'Preferred country', state: 'Preferred state', district: 'Preferred district', maritalStatus: 'Preferred marital status', education: 'Preferred education', occupation: 'Preferred occupation'};
export function evaluatePreferences(prefs: Json, candidate: Json): {eligible: boolean; reasons: string[]; score: number} {
  const reasons: string[] = []; let score = 0;
  for (const key of preferenceKeys) {
    const p = prefs[key]; if (!p) continue;
    const value = candidate[key];
    const match = value !== undefined && value !== null && value !== '' && (key === 'age'
      ? value >= p.value.min && value <= p.value.max
      : String(value).toLocaleLowerCase() === String(p.value).toLocaleLowerCase());
    if (p.mandatory && !match) return {eligible: false, reasons: [], score: 0};
    if (match) { reasons.push(reasonLabels[key]); if (!p.mandatory) score++; }
  }
  return {eligible: true, reasons, score};
}
export function matchProfiles(me: Json, candidate: Json, mine: Json, theirs: Json) {
  if (me.profileId === candidate.profileId || me.partnerType !== candidate.gender || candidate.partnerType !== me.gender)
    return {eligible: false, reasons: [], score: 0};
  const forward = evaluatePreferences(mine, candidate), backward = evaluatePreferences(theirs, me);
  return {...forward, eligible: forward.eligible && backward.eligible};
}
export function discoverable(profileId: string, profile: Json, privateData: Json, now = new Date()): Json {
  // Explicit allowlist: never spread a private record into a discovery response.
  const data: Json = {profileId, revision: profile.revision, age: ageAt(privateData.dob, now), hasPhoto: !!profile.photoId};
  for (const key of ['displayName', 'gender', 'partnerType', 'country', 'state', 'district', 'town', 'maritalStatus', 'education', 'occupation', 'introduction', 'familyIntroduction', 'height']) data[key] = profile.publicData[key] ?? '';
  return data;
}

// Only small, non-interlaced 8-bit RGB/RGBA PNGs. Strip ancillary metadata.
// The browser resizes and re-encodes selected images before upload.
export function cleanPng(base64: unknown): Buffer {
  if (typeof base64 !== 'string' || base64.length > 220_000 || !/^[A-Za-z0-9+/]*={0,2}$/.test(base64)) fail('Choose a smaller photo.');
  const bytes = Buffer.from(base64 as string, 'base64');
  if (bytes.length < 45 || bytes.length > 160_000 || bytes.subarray(0, 8).toString('hex') !== '89504e470d0a1a0a') fail('Upload a valid PNG photo.');
  const chunks: Buffer[] = [bytes.subarray(0, 8)], data: Buffer[] = [];
  let offset = 8, width = 0, height = 0, channels = 0, ended = false, seenHeader = false;
  while (offset + 12 <= bytes.length) {
    const length = bytes.readUInt32BE(offset), end = offset + length + 12;
    if (end > bytes.length) fail('The photo is incomplete.');
    const kind = bytes.toString('ascii', offset + 4, offset + 8), chunk = bytes.subarray(offset, end);
    let crc = 0xffffffff;
    for (const byte of chunk.subarray(4, chunk.length - 4)) {
      crc ^= byte; for (let n = 0; n < 8; n++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
    }
    if (((crc ^ 0xffffffff) >>> 0) !== chunk.readUInt32BE(chunk.length - 4)) fail('The photo is damaged.');
    if (kind === 'IHDR') {
      if (seenHeader || offset !== 8 || length !== 13) fail('Invalid photo header.');
      seenHeader = true; width = bytes.readUInt32BE(offset + 8); height = bytes.readUInt32BE(offset + 12);
      const color = bytes[offset + 17]; channels = color === 6 ? 4 : color === 2 ? 3 : 0;
      if (!width || !height || width > 512 || height > 512 || !channels || bytes[offset + 16] !== 8 || bytes[offset + 18] || bytes[offset + 19] || bytes[offset + 20]) fail('Choose a photo no larger than 512 pixels.');
      chunks.push(chunk);
    } else if (kind === 'IDAT') { if (!seenHeader) fail('Invalid photo.'); data.push(chunk.subarray(8, -4)); chunks.push(chunk); }
    else if (kind === 'IEND') { if (length || !data.length || end !== bytes.length) fail('Invalid photo.'); chunks.push(chunk); ended = true; break; }
    else if (kind[0] === kind[0].toUpperCase()) fail('Unsupported photo format.');
    offset = end;
  }
  if (!ended) fail('The photo is incomplete.');
  try {
    const raw = inflateSync(Buffer.concat(data), {maxOutputLength: (width * channels + 1) * height});
    if (raw.length !== (width * channels + 1) * height) fail('Invalid photo data.');
    for (let i = 0; i < height; i++) if (raw[i * (width * channels + 1)] > 4) fail('Invalid photo data.');
  } catch { fail('The photo could not be decoded.'); }
  return Buffer.concat(chunks);
}
