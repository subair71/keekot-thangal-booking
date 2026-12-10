import {pngFixture} from './nikah_fixtures.js';
import {test, after} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {initializeTestEnvironment, assertFails} from '@firebase/rules-unit-testing';
import {doc, getDoc, getDocs, collection, setDoc} from 'firebase/firestore';
import {NikahService} from '../src/nikah_service.js';
import {Json} from '../src/nikah_domain.js';

if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Nikah integration tests require the Firestore emulator.');
const projectId = 'demo-keekot-thangal', app = initializeApp({projectId}, 'nikah-tests'), db = getFirestore(app);
const admin = {uid: 'nikah-admin', phone: '+919999900000', admin: true};
const actor = (id: string) => ({uid: `nikah-${id}`, phone: '+919999900001'});
const service = new NikahService(db, async uid => {if (uid === 'unverified') throw new Error('Unverified visitor');}, () => Date.parse('2026-11-16T00:00:00Z'));
const input = (gender = 'Man'): Json => ({publicData: {displayName: 'Fictional visitor', gender, partnerType: gender === 'Man' ? 'Woman' : 'Man', country: 'India', state: 'Kerala', district: 'Thrissur', town: 'Chavakkad', maritalStatus: 'Never married', education: 'Graduate', occupation: 'Teacher', introduction: 'Fictional emulator profile.'}, privateData: {fullName: 'Fictional Private Name', dob: '1998-01-01', phone: '+919999900001', guardianPhone: '+919999900002', guardianName: 'Fictional guardian', consent: true}, preferences: {}, expectedRevision: 0, submit: true});
async function create(id: string, gender = 'Man', approve = false) {
  const a = actor(id), p = await service.save(a, input(gender));
  if (approve) await service.moderate(admin, {...p, expectedRevision: p.revision, action: 'approve'});
  return {a, id: p.profileId};
}
async function read(id: string) {return (await db.doc(`nikahProfiles/${id}`).get()).data()!;}
after(async () => {await db.terminate(); await deleteApp(app);});

test('Nikah transactions, contact authorization and direct access rules', async t => {
  await db.doc('settings/nikah').delete();
  await t.test('coming soon blocks visitor callable operations and ignores client launch flags', async () => {
    for (const operation of ['save', 'mine', 'browse', 'detail', 'photo', 'requestContact']) {
      await assert.rejects(() => service.execute(actor('not-launched'), {...input(), operation, enabled: true, admin: true}), /coming soon/);
    }
    assert.equal((await db.doc('nikahOwners/nikah-not-launched').get()).exists, false);
    assert.equal((await service.execute(admin, {operation: 'mine'})).profile, null);
  });
  await t.test('only an explicit trusted boolean launch setting opens visitor operations', async () => {
    await db.doc('settings/nikah').set({enabled: 'true'});
    await assert.rejects(() => service.execute(actor('not-launched'), {operation: 'mine'}), /coming soon/);
    await db.doc('settings/nikah').set({enabled: true});
    assert.equal((await service.execute(actor('not-launched'), {operation: 'mine'})).profile, null);
    await db.doc('settings/nikah').delete();
  });
  for (const name of ['nikahProfiles', 'nikahPrivate', 'nikahPreferences', 'nikahOwners', 'nikahDiscovery', 'nikahRequests', 'nikahBlocks', 'nikahAudit', 'nikahReports']) await db.recursiveDelete(db.collection(name));
  await t.test('dashboard totals span pages and exclude deleted drafts', async () => {
    const profiles = db.collection('nikahProfiles');
    const batch = db.batch();
    for (let i = 0; i < 23; i++) batch.set(profiles.doc(`summary-${i}`), {status: 'pending', deleted: false});
    batch.set(profiles.doc('summary-legacy'), {status: 'draft'});
    batch.set(profiles.doc('summary-deleted'), {status: 'draft', deleted: true});
    await batch.commit();
    await db.doc('settings/nikah').set({enabled: true});
    try {
      await assert.rejects(() => service.execute(actor('visitor'), {operation: 'dashboard', admin: true}), /Administrator/);
      assert.deepEqual((await service.execute(admin, {operation: 'dashboard'})).counts,
        {draft: 1, pending: 23, approved: 0, rejected: 0, suspended: 0});
      assert.equal((await service.adminQueue(admin, {status: 'pending'})).items.length, 20);
    } finally {
      await db.recursiveDelete(profiles);
      await db.doc('settings/nikah').delete();
    }
  });
  await t.test('visitor saves a draft, submits it and appears in browse only after approval', async () => {
    const owner = actor('registration'), viewer = actor('browser');
    await db.doc('settings/nikah').set({enabled: true});
    try {
      assert.equal((await service.execute(owner, {operation: 'mine'})).profile, null);
      const draft = await service.execute(owner, {...input(), operation: 'save', submit: false});
      assert.equal(draft.status, 'draft');
      const saved = (await service.execute(owner, {operation: 'mine'})).profile;
      const pending = await service.execute(owner, {...saved, operation: 'save', expectedRevision: saved.revision, submit: true});
      assert.equal(pending.status, 'pending');
      const query = {operation: 'browse', filters: {profileId: draft.profileId}};
      assert.equal((await service.execute(viewer, query)).items.length, 0);
      await service.execute(admin, {operation: 'moderate', action: 'approve', ...pending, expectedRevision: pending.revision});
      const result = await service.execute(viewer, query);
      assert.equal(result.items[0].profileId, draft.profileId);
      assert.equal(result.items[0].privateData, undefined);
      assert.equal((await service.execute(owner, query)).items.length, 0);
    } finally {
      await db.doc('settings/nikah').delete();
    }
  });
  await t.test('withdrawn consent hides an approved profile and requires review after resubmission', async () => {
    const owner = await create('withdraw', 'Woman', true), viewer = await create('withdraw-viewer', 'Man', true);
    const profile = (await service.mine(owner.a)).profile!;
    const query = {filters: {profileId: owner.id}};
    await service.requestContact(viewer.a, owner.id);
    const requestId = `${viewer.id}_${owner.id}`;
    await service.respond(owner.a, {requestId, accept: true, fields: ['phone']});
    const draft = await service.save(owner.a, {...profile, expectedRevision: profile.revision,
      privateData: {...profile.privateData, consent: false}, submit: false});
    assert.equal(draft.status, 'draft');
    assert.equal((await db.doc(`nikahDiscovery/${owner.id}`).get()).exists, false);
    // Older records can still have an approved status and a stale discovery entry.
    await db.doc(`nikahProfiles/${owner.id}`).update({status: 'approved'});
    await db.doc(`nikahDiscovery/${owner.id}`).set({profileId: owner.id});
    assert.equal((await service.browse(viewer.a, query)).items.length, 0);
    assert.equal((await service.browse(viewer.a, {...query, matches: true})).items.length, 0);
    await assert.rejects(() => service.detail(viewer.a, owner.id));
    await assert.rejects(() => service.detail(viewer.a, owner.id, true));
    await assert.rejects(() => service.requestContact(viewer.a, owner.id));
    await assert.rejects(() => service.contactRead(viewer.a, requestId));
    assert.equal((await service.contacts(owner.a, {})).items.length, 0);
    const restored = await service.save(owner.a, {...profile, expectedRevision: draft.revision, submit: false});
    assert.equal(restored.status, 'draft');
    assert.equal((await service.browse(viewer.a, query)).items.length, 0);
    const pending = await service.save(owner.a, {...profile, expectedRevision: restored.revision, submit: true});
    assert.equal(pending.status, 'pending');
    await service.moderate(admin, {...pending, expectedRevision: pending.revision, action: 'approve'});
    assert.equal((await service.browse(viewer.a, {...query, matches: true})).items.length, 1);
    await assert.rejects(() => service.contactRead(viewer.a, requestId));
  });
  await t.test('simultaneous registration reserves exactly one owner profile', async () => {
    const results = await Promise.allSettled(Array.from({length: 8}, () => service.save(actor('duplicate'), input())));
    assert.equal(results.filter(x => x.status === 'fulfilled').length, 1);
    assert.equal((await db.collection('nikahProfiles').where('ownerId', '==', actor('duplicate').uid).get()).size, 1);
  });
  const a = await create('alice', 'Woman'), b = await create('bob', 'Man', true);
  await t.test('pending is hidden from browse, detail and photos while owner can read status', async () => {
    assert.equal((await service.mine(a.a)).profile?.status, 'pending');
    assert.equal((await service.browse(b.a, {})).items.some(p => p.profileId === a.id), false);
    await assert.rejects(() => service.detail(b.a, a.id));
    await assert.rejects(() => service.detail(b.a, a.id, true));
    assert.ok((await service.browse(a.a, {matches: true})).items.some(p => p.profileId === b.id));
  });
  await t.test('self approval, owner changes and client admin impersonation fail', async () => {
    await assert.rejects(() => service.moderate(a.a, {profileId: a.id, expectedRevision: 1, action: 'approve', admin: true}));
    await assert.rejects(() => service.save(b.a, {...input(), profileId: a.id, expectedRevision: 1, ownerId: a.a.uid}));
    await assert.rejects(() => service.review(b.a, a.id));
    await assert.rejects(() => service.execute({...b.a, khadim: true}, {operation: 'mine'}));
  });
  await t.test('editing during moderation invalidates the reviewed revision', async () => {
    await service.save(a.a, {...input('Woman'), expectedRevision: 1, publicData: {...input('Woman').publicData, displayName: 'Revised fictional visitor'}});
    await assert.rejects(() => service.moderate(admin, {profileId: a.id, expectedRevision: 1, action: 'approve'}));
    await service.moderate(admin, {profileId: a.id, expectedRevision: 2, action: 'approve'});
    assert.equal((await service.detail(b.a, a.id)).profile?.displayName, 'Revised fictional visitor');
  });
  await t.test('private preferences keep approval; public edits remove publication', async () => {
    const p = (await service.mine(a.a)).profile!;
    await service.save(a.a, {...p, expectedRevision: p.revision, preferences: {district: {value: 'Thrissur', mandatory: false}}});
    assert.equal((await read(a.id)).status, 'approved');
    const next = (await service.mine(a.a)).profile!;
    await service.save(a.a, {...next, expectedRevision: next.revision, publicData: {...next.publicData, introduction: 'A revised introduction'}, submit: true});
    assert.equal((await read(a.id)).status, 'pending');
    await assert.rejects(() => service.detail(b.a, a.id));
    await service.moderate(admin, {profileId: a.id, expectedRevision: (await read(a.id)).revision, action: 'approve'});
  });
  await t.test('exact profile search cannot bypass matching, blocks or self-exclusion', async () => {
    assert.equal((await service.browse(a.a, {filters: {profileId: a.id}})).items.length, 0);
    const p = (await service.mine(a.a)).profile!;
    await service.save(a.a, {...p, expectedRevision: p.revision, preferences: {age: {value: {min: 40, max: 60}, mandatory: true}}});
    assert.equal((await service.browse(a.a, {matches: true, filters: {profileId: b.id}})).items.length, 0);
  });
  await t.test('pending requests reveal nothing; acceptance reveals only selected fields', async () => {
    await Promise.all(Array.from({length: 4}, () => service.requestContact(b.a, a.id)));
    const requestId = `${b.id}_${a.id}`;
    assert.equal((await db.collection('nikahRequests').where('sourceId', '==', b.id).get()).size, 1);
    await assert.rejects(() => service.contactRead(b.a, requestId));
    await assert.rejects(() => service.respond(b.a, {requestId, accept: true, fields: ['phone']}));
    await service.respond(a.a, {requestId, accept: true, fields: ['phone']});
    assert.deepEqual((await service.contactRead(b.a, requestId)).details, {phone: '+919999900001'});
    await assert.rejects(() => service.contactRead(actor('stranger'), requestId));
  });
  await t.test('block hides both profiles and revokes contact even after unblock', async () => {
    await service.block(a.a, {profileId: b.id, blocked: true});
    assert.ok((await service.blocks(a.a, {})).items.some(p => p.profileId === b.id));
    await assert.rejects(() => service.detail(a.a, b.id)); await assert.rejects(() => service.detail(b.a, a.id));
    await assert.rejects(() => service.contactRead(b.a, `${b.id}_${a.id}`));
    assert.equal((await service.browse(b.a, {filters: {profileId: a.id}})).items.length, 0);
    await service.block(a.a, {profileId: b.id, blocked: false});
    await assert.rejects(() => service.contactRead(b.a, `${b.id}_${a.id}`));
    assert.equal((await service.requestContact(b.a, a.id)).status, 'pending');
    const requestId = `${b.id}_${a.id}`;
    await service.respond(a.a, {requestId, accept: false});
    assert.equal((await service.contacts(b.a, {incoming: false})).items.find(p => p.requestId === requestId)?.status, 'declined');
    await assert.rejects(() => service.contactRead(b.a, requestId));
  });
  await t.test('pause, suspension, edits and deletion never silently republish', async () => {
    await service.activity(a.a, {profileId: a.id, expectedRevision: (await read(a.id)).revision, active: false});
    await assert.rejects(() => service.detail(b.a, a.id)); await assert.rejects(() => service.requestContact(b.a, a.id));
    await service.activity(a.a, {profileId: a.id, expectedRevision: (await read(a.id)).revision, active: true});
    await service.moderate(admin, {profileId: a.id, expectedRevision: (await read(a.id)).revision, action: 'suspend', reason: 'Test moderation'});
    const p = (await service.mine(a.a)).profile!;
    await service.save(a.a, {...p, expectedRevision: p.revision, submit: true});
    assert.equal((await read(a.id)).status, 'suspended');
    await service.activity(a.a, {profileId: a.id, expectedRevision: (await read(a.id)).revision, action: 'delete', confirm: true});
    assert.equal((await db.doc(`nikahPrivate/${a.id}`).get()).exists, false);
    await assert.rejects(() => service.detail(b.a, a.id, true));
    assert.equal((await service.mine(a.a)).profile, null);
  });
  await t.test('rejection and correction requests explain the decision and allow resubmission', async () => {
    const owner = await create('corrections');
    for (const action of ['reject', 'corrections']) {
      const revision = (await read(owner.id)).revision;
      await service.moderate(admin, {profileId: owner.id, expectedRevision: revision, action, reason: 'Please revise the introduction'});
      const profile = (await service.mine(owner.a)).profile!;
      assert.equal(profile.status, 'rejected');
      assert.equal(profile.moderationReason, 'Please revise the introduction');
      const pending = await service.save(owner.a, {...profile, expectedRevision: revision, submit: true});
      assert.equal(pending.status, 'pending');
    }
  });
  await t.test('admin creation requires consent and verified owner; creation never publishes', async () => {
    await assert.rejects(() => service.save(admin, {...input(), ownerId: 'unverified', ownerConsent: true}));
    await assert.rejects(() => service.save(admin, {...input(), ownerId: actor('admin-owner').uid}));
    const p = await service.save(admin, {...input(), ownerId: actor('admin-owner').uid, ownerConsent: true});
    const saved = await read(p.profileId);
    assert.equal(saved.ownerId, actor('admin-owner').uid); assert.equal(saved.creatorId, admin.uid); assert.equal(saved.status, 'pending');
    await assert.rejects(() => service.detail(b.a, p.profileId));
  });
  await t.test('reports and audit events are restricted to administrators', async () => {
    await service.report(actor('reporter'), {profileId: b.id, reason: 'Fictional test report'});
    await assert.rejects(() => service.reports(b.a, {})); await assert.rejects(() => service.auditEvents(b.a, {profileId: b.id}));
    const [report] = (await service.reports(admin, {})).items;
    assert.ok(report);
    await service.resolveReport(admin, {reportId: report.reportId, reason: 'Reviewed the test profile'});
    assert.ok(!(await service.reports(admin, {})).items.some(item => item.reportId === report.reportId));
    assert.ok((await service.auditEvents(admin, {profileId: b.id})).items.length);
  });
  await t.test('photo edits withdraw publication, strip metadata, require reapproval and obey blocks', async () => {
    const photo = await create('photo-owner', 'Woman', true);
    await service.photoSave(photo.a, {profileId: photo.id, expectedRevision: 1, base64: pngFixture().toString('base64')});
    assert.equal((await read(photo.id)).status, 'draft');
    await assert.rejects(() => service.detail(b.a, photo.id, true));
    const p = (await service.mine(photo.a)).profile!;
    await service.save(photo.a, {...p, expectedRevision: p.revision, submit: true});
    await service.moderate(admin, {profileId: photo.id, expectedRevision: (await read(photo.id)).revision, action: 'approve'});
    const image = await service.detail(b.a, photo.id, true);
    assert.ok(image.base64); assert.equal(Buffer.from(image.base64, 'base64').includes(Buffer.from('Private metadata')), false);
    await service.block(b.a, {profileId: photo.id, blocked: true});
    await assert.rejects(() => service.detail(b.a, photo.id, true));
  });
  await t.test('all direct reads, list queries and writes are denied even with an admin token', async () => {
    const env = await initializeTestEnvironment({projectId, firestore: {rules: await readFile('../firestore.rules', 'utf8')}});
    try {
      for (const context of [env.unauthenticatedContext(), env.authenticatedContext(b.a.uid), env.authenticatedContext(admin.uid, {admin: true})]) {
        for (const name of ['nikahProfiles', 'nikahPrivate', 'nikahDiscovery', 'nikahPreferences', 'nikahPhotos', 'nikahOwners', 'nikahRequests', 'nikahAudit', 'nikahReports', 'nikahBlocks']) {
          const firestore = context.firestore();
          await assertFails(getDoc(doc(firestore, name, b.id)));
          await assertFails(getDocs(collection(firestore, name)));
          await assertFails(setDoc(doc(firestore, name, b.id), {status: 'approved', ownerId: b.a.uid}));
        }
      }
    } finally {await env.cleanup();}
  });
});
