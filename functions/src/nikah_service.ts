import {randomBytes} from 'node:crypto';
import {Firestore, FieldPath, Transaction} from 'firebase-admin/firestore';
import {Actor} from './booking_service.js';
import {cleanPng, discoverable, fail, identifier, Json, live, matchProfiles, pairKey, statuses, string, validateProfile} from './nikah_domain.js';

const pageSize = 20, scanLimit = 80;
export class NikahService {
  constructor(private db: Firestore, private verifiedVisitor: (uid: string) => Promise<void>, private clock: () => number = Date.now) {}
  private profile(id: string) { return this.db.doc(`nikahProfiles/${identifier(id)}`); }
  private privateRef(id: string) { return this.db.doc(`nikahPrivate/${identifier(id)}`); }
  private prefsRef(id: string) { return this.db.doc(`nikahPreferences/${identifier(id)}`); }
  private admin(a: Actor) { if (!a.admin) fail('Administrator access required.', 'permission-denied'); }
  private own(a: Actor, p: Json) { if (p.ownerId !== a.uid && !a.admin) fail('You cannot change this profile.', 'permission-denied'); }
  private exists(p?: Json): asserts p is Json { if (!p || p.deleted) fail('This profile is unavailable.', 'not-found'); }
  private audit(tx: Transaction, a: Actor, id: string, action: string, revision: number, reason = '') {
    tx.create(this.db.collection('nikahAudit').doc(), {actorId: a.uid, profileId: id, action, revision, reason, at: this.clock()});
  }
  async mine(a: Actor) {
    const owner = await this.db.doc(`nikahOwners/${a.uid}`).get();
    return owner.exists ? this.review(a, owner.data()!.profileId) : {profile: null};
  }
  async review(a: Actor, profileId: string): Promise<{profile: Json}> {
    const id = identifier(profileId);
    return this.db.runTransaction(async tx => {
      const [p, priv, prefs] = await tx.getAll(this.profile(id), this.privateRef(id), this.prefsRef(id));
      const profile = p.data(); this.exists(profile); this.own(a, profile);
      return {profile: {...profile, profileId: id, privateData: priv.data() ?? {}, preferences: prefs.data()?.values ?? {}}};
    });
  }
  async save(a: Actor, data: Json) {
    const ownerId = a.admin && data.ownerId ? identifier(data.ownerId) : a.uid;
    if (ownerId !== a.uid) {
      this.admin(a);

    }
    // Auth Admin lookup confirms the account, not a supplied phone number.
    await this.verifiedVisitor(ownerId);
    const settings = (await this.db.doc('settings/nikah').get()).data() ?? {};
    const minimumAge = Number.isInteger(settings.minimumAge) ? Math.max(18, settings.minimumAge) : 18;
    const checked = validateProfile(data, data.submit === true, minimumAge, new Date(this.clock()));
    const candidateId = 'NK-' + randomBytes(8).toString('hex').toUpperCase();
    return this.db.runTransaction(async tx => {
      const ownerRef = this.db.doc(`nikahOwners/${ownerId}`), owner = await tx.get(ownerRef);
      const id = owner.data()?.profileId ?? candidateId, ref = this.profile(id);
      const [oldSnap, oldPrivate] = await tx.getAll(ref, this.privateRef(id));
      const old = oldSnap.data();
      if (!old && ownerId !== a.uid && data.ownerConsent !== true) fail('Confirm the adult owner has explicitly consented.');
      if (old) this.own(a, old);
      if ((old?.revision ?? 0) !== data.expectedRevision) fail('This profile changed. Reload it before saving.', 'aborted');
      if (data.profileId && data.profileId !== id) fail('Profile ownership cannot be changed.', 'permission-denied');
      const revision = (old?.revision ?? 0) + 1;
      const changed = !old || JSON.stringify(Object.entries(old.publicData).sort()) !== JSON.stringify(Object.entries(checked.publicData).sort()) || oldPrivate.data()?.dob !== checked.privateData.dob;
      let status = old?.status ?? 'draft';
      const needsReview = changed || oldPrivate.data()?.consent !== true || checked.privateData.consent !== true;
      if (status !== 'suspended') {
        if (data.submit === true) status = status === 'approved' && !needsReview ? 'approved' : 'pending';
        else if (needsReview) status = 'draft';
      }
      const privateChanged = JSON.stringify(Object.entries(oldPrivate.data() ?? {}).sort()) !== JSON.stringify(Object.entries(checked.privateData).sort());
      const profile: Json = {ownerId, creatorId: old?.creatorId ?? a.uid, publicData: checked.publicData,
        status, active: old?.active ?? true, revision, photoId: old?.photoId ?? '',
        createdAt: old?.createdAt ?? this.clock(), updatedAt: this.clock(),
        contactEpoch: (old?.contactEpoch ?? 0) + (changed || privateChanged ? 1 : 0),
        moderationReason: old?.moderationReason ?? '', deleted: false};
      tx.set(ownerRef, {profileId: id}); tx.set(ref, profile);
      tx.set(this.privateRef(id), checked.privateData); tx.set(this.prefsRef(id), {values: checked.preferences});
      const discovery = this.db.doc(`nikahDiscovery/${id}`);
      if (live(profile, checked.privateData)) tx.set(discovery, this.indexData(id, profile, checked.privateData)); else tx.delete(discovery);
      this.audit(tx, a, id, data.submit ? 'submit' : 'save', revision);
      return {profileId: id, revision, status};
    });
  }
  private indexData(id: string, profile: Json, priv: Json) {
    // Age is calculated afresh for every response. Query age filtering happens
    // only on bounded server pages so stored birthdays are never discoverable.
    return {...discoverable(id, profile, priv, new Date(this.clock())), publishedAt: this.clock()};
  }
  async moderate(a: Actor, data: Json) {
    this.admin(a); const id = identifier(data.profileId), action = data.action;
    if (!['approve', 'reject', 'corrections', 'suspend'].includes(action)) fail('Choose a moderation action.');
    const reason = string(data.reason, 1000, action !== 'approve');
    return this.db.runTransaction(async tx => {
      const [p, priv] = await tx.getAll(this.profile(id), this.privateRef(id));
      const profile = p.data(); this.exists(profile);
      if (profile.revision !== data.expectedRevision) fail('The owner edited this profile. Review the latest revision.', 'aborted');
      if (action === 'approve' && profile.status !== 'pending') fail('Only a pending revision can be approved.', 'failed-precondition');
      if (action === 'approve') {
        const config = await tx.get(this.db.doc('settings/nikah'));
        validateProfile({publicData: profile.publicData, privateData: priv.data()}, true, Math.max(18, config.data()?.minimumAge ?? 18), new Date(this.clock()));
      }
      const status = action === 'approve' ? 'approved' : action === 'suspend' ? 'suspended' : 'rejected';
      const updated = {...profile, status, moderationReason: reason, reviewedRevision: profile.revision, reviewedBy: a.uid,
        reviewedAt: this.clock(), updatedAt: this.clock(), contactEpoch: profile.contactEpoch + 1};
      tx.set(this.profile(id), updated);
      if (live(updated, priv.data())) tx.set(this.db.doc(`nikahDiscovery/${id}`), this.indexData(id, updated, priv.data()!));
      else tx.delete(this.db.doc(`nikahDiscovery/${id}`));
      this.audit(tx, a, id, action, profile.revision, reason); return {status};
    });
  }
  async activity(a: Actor, data: Json) {
    const id = identifier(data.profileId);
    return this.db.runTransaction(async tx => {
      const [p, priv] = await tx.getAll(this.profile(id), this.privateRef(id));
      const profile = p.data(); this.exists(profile); this.own(a, profile);
      if (profile.revision !== data.expectedRevision) fail('Reload the latest profile.', 'aborted');
      const deleting = data.action === 'delete';
      if (deleting && data.confirm !== true) fail('Confirm profile deletion.');
      if (!deleting && typeof data.active !== 'boolean') fail('Choose profile visibility.');
      const next = {...profile, active: deleting ? false : data.active, revision: profile.revision + 1,
        contactEpoch: profile.contactEpoch + 1, updatedAt: this.clock()};
      if (deleting) {
        tx.set(this.profile(id), {ownerId: profile.ownerId, creatorId: profile.creatorId, deleted: true, status: 'draft', active: false,
          revision: next.revision, contactEpoch: next.contactEpoch, updatedAt: this.clock()});
        tx.delete(this.privateRef(id)); tx.delete(this.prefsRef(id)); tx.delete(this.db.doc(`nikahOwners/${profile.ownerId}`));
        if (profile.photoId) tx.delete(this.db.doc(`nikahPhotos/${profile.photoId}`));
      } else tx.set(this.profile(id), next);
      if (!deleting && live(next, priv.data())) tx.set(this.db.doc(`nikahDiscovery/${id}`), this.indexData(id, next, priv.data()!));
      else tx.delete(this.db.doc(`nikahDiscovery/${id}`));
      this.audit(tx, a, id, deleting ? 'delete' : data.active ? 'resume' : 'pause', next.revision);
      return {updated: true};
    });
  }
  async photoSave(a: Actor, data: Json) {
    const id = identifier(data.profileId), photo = data.remove === true ? null : cleanPng(data.base64);
    const photoId = randomBytes(16).toString('hex');
    return this.db.runTransaction(async tx => {
      const snap = await tx.get(this.profile(id)), p = snap.data(); this.exists(p); this.own(a, p);
      if (p.revision !== data.expectedRevision) fail('Reload the latest profile before changing its photo.', 'aborted');
      if (p.photoId) tx.delete(this.db.doc(`nikahPhotos/${p.photoId}`));
      if (photo) tx.create(this.db.doc(`nikahPhotos/${photoId}`), {profileId: id, bytes: photo});
      tx.update(this.profile(id), {photoId: photo ? photoId : '', status: p.status === 'suspended' ? 'suspended' : 'draft',
        revision: p.revision + 1, contactEpoch: p.contactEpoch + 1, updatedAt: this.clock()});
      tx.delete(this.db.doc(`nikahDiscovery/${id}`)); this.audit(tx, a, id, 'photo', p.revision + 1);
      return {updated: true};
    });
  }
  private async allowed(tx: Transaction, a: Actor, id: string, ownerAccess = false) {
    const [p, priv] = await tx.getAll(this.profile(id), this.privateRef(id)), profile = p.data(); this.exists(profile);
    const pair = await tx.get(this.db.doc(`nikahBlocks/${pairKey(a.uid, profile.ownerId)}`));
    if (pair.data()?.blockedBy?.length) fail('This profile is unavailable.', 'not-found');
    if (!(ownerAccess && (profile.ownerId === a.uid || a.admin)) && !live(profile, priv.data())) fail('This profile is unavailable.', 'not-found');
    return {profile, privateData: priv.data() ?? {}};
  }
  async detail(a: Actor, id: string, photo = false) {
    return this.db.runTransaction(async tx => {
      const {profile, privateData} = await this.allowed(tx, a, identifier(id), photo);
      if (photo) {
        const image = profile.photoId ? await tx.get(this.db.doc(`nikahPhotos/${profile.photoId}`)) : null;
        return {base64: image?.data()?.bytes?.toString('base64') ?? null};
      }
      return {profile: discoverable(id, profile, privateData, new Date(this.clock()))};
    });
  }
  async browse(a: Actor, data: Json) {
    const filters = data.filters ?? {}, matches = data.matches === true;
    const mine = matches ? (await this.mine(a)).profile : null;
    if (matches && (!mine || mine.status === 'draft')) fail('Submit your profile and preferences to see matches.', 'failed-precondition');
    for (const key of ['minAge', 'maxAge']) if (filters[key] && (!Number.isInteger(Number(filters[key])) || Number(filters[key]) < 18 || Number(filters[key]) > 120)) fail('Choose a valid age range.');
    if (filters.minAge && filters.maxAge && Number(filters.minAge) > Number(filters.maxAge)) fail('Choose a valid age range.');
    const profileId = filters.profileId ? identifier(filters.profileId) : '';
    let query: FirebaseFirestore.Query = this.db.collection('nikahDiscovery').orderBy(FieldPath.documentId());
    if (profileId) query = query.where(FieldPath.documentId(), '==', profileId);
    else if (data.cursor) query = query.startAfter(identifier(data.cursor));
    // Every request reads at most 80 candidate IDs; response at most 20.
    const snapshot = await query.limit(scanLimit).get(), items: Json[] = [];
    let scanned = 0, cursor: string | null = null;
    for (const candidate of snapshot.docs) {
      scanned++; cursor = candidate.id;
      const item = await this.db.runTransaction(async tx => {
        const [p, priv, pref] = await tx.getAll(this.profile(candidate.id), this.privateRef(candidate.id), this.prefsRef(candidate.id));
        const profile = p.data(); if (!live(profile, priv.data()) || profile!.ownerId === a.uid) return null;
        const pair = await tx.get(this.db.doc(`nikahBlocks/${pairKey(a.uid, profile!.ownerId)}`));
        if (pair.data()?.blockedBy?.length) return null;
        const value = discoverable(candidate.id, profile!, priv.data()!, new Date(this.clock()));
        for (const key of ['country', 'state', 'district', 'gender', 'partnerType', 'maritalStatus', 'education', 'occupation']) {
          const requested = string(filters[key], 100);
          if (requested && String(value[key]).toLowerCase() !== requested.toLowerCase()) return null;
        }
        if ((filters.minAge && value.age < Number(filters.minAge)) || (filters.maxAge && value.age > Number(filters.maxAge))) return null;
        if (matches) {
          // Re-read requester in the transaction; their latest preferences and
          // visibility cannot race with generating this candidate's response.
          const [current, currentPriv, currentPrefs] = await tx.getAll(this.profile(mine!.profileId), this.privateRef(mine!.profileId), this.prefsRef(mine!.profileId));
          const me = current.data(); if (!me || me.deleted || me.status === 'draft') return null;
          const match = matchProfiles(discoverable(mine!.profileId, me, currentPriv.data()!, new Date(this.clock())), value, currentPrefs.data()?.values ?? {}, pref.data()?.values ?? {});
          if (!match.eligible) return null;
          return {...value, reasons: match.reasons, score: match.score};
        }
        return value;
      });
      if (item) items.push(item);
      if (items.length === pageSize) break;
    }
    if (matches) items.sort((x, y) => y.score - x.score || x.profileId.localeCompare(y.profileId));
    else if (data.sort === 'age') items.sort((x, y) => x.age - y.age || x.profileId.localeCompare(y.profileId));
    return {items: items.map(({score: _score, ...item}) => item), nextCursor: scanned === snapshot.size && snapshot.size < scanLimit ? null : cursor,
      scanned, sortScope: 'page'};
  }
  async dashboard(a: Actor) {
    this.admin(a);
    const profiles = this.db.collection('nikahProfiles');
    return this.db.runTransaction(async tx => {
      const entries = await Promise.all(statuses.map(async status => {
        const snapshot = await tx.get(profiles.where('status', '==', status).count());
        return [status, snapshot.data().count] as const;
      }));
      const counts = Object.fromEntries(entries);
      // activity(delete) stores tombstones as drafts. Subtract them at the
      // same read time, keeping earlier profiles without a deleted flag.
      const deleted = await tx.get(profiles.where('deleted', '==', true).count());
      counts.draft -= deleted.data().count;
      return {counts};
    }, {readOnly: true});
  }
  async adminQueue(a: Actor, data: Json) {
    this.admin(a); const status = data.status || 'pending';
    if (!statuses.includes(status)) fail('Choose a profile status.');
    let query = this.db.collection('nikahProfiles').where('status', '==', status).orderBy(FieldPath.documentId());
    if (data.cursor) query = query.startAfter(identifier(data.cursor));
    const page = await query.limit(pageSize).get();
    return {items: page.docs.filter(d => !d.data().deleted).map(d => ({profileId: d.id, displayName: d.data().publicData?.displayName, revision: d.data().revision, active: d.data().active, status})),
      nextCursor: page.size === pageSize ? page.docs.at(-1)!.id : null};
  }
  private async contactPair(tx: Transaction, a: Actor, targetId: string) {
    const owner = await tx.get(this.db.doc(`nikahOwners/${a.uid}`));
    if (!owner.exists) fail('An approved, active profile is required.', 'failed-precondition');
    const sourceId = owner.data()!.profileId;
    if (sourceId === targetId) fail('Choose another profile.');
    const [s, t, sourcePrivate, targetPrivate] = await tx.getAll(
      this.profile(sourceId), this.profile(targetId), this.privateRef(sourceId), this.privateRef(targetId));
    const source = s.data(), target = t.data();
    if (!live(source, sourcePrivate.data()) || !live(target, targetPrivate.data())) fail('Both profiles must be approved and active.', 'failed-precondition');
    const pairRef = this.db.doc(`nikahBlocks/${pairKey(a.uid, target!.ownerId)}`), pair = await tx.get(pairRef);
    if (pair.data()?.blockedBy?.length) fail('Contact is unavailable.', 'permission-denied');
    return {sourceId, source: source!, target: target!, pairEpoch: pair.data()?.epoch ?? 0};
  }
  async requestContact(a: Actor, targetId: string) {
    const id = identifier(targetId);
    return this.db.runTransaction(async tx => {
      const {sourceId, source, target, pairEpoch} = await this.contactPair(tx, a, id);
      const ref = this.db.doc(`nikahRequests/${sourceId}_${id}`), prior = (await tx.get(ref)).data();
      if (prior && prior.sourceEpoch === source.contactEpoch && prior.targetEpoch === target.contactEpoch && prior.pairEpoch === pairEpoch) return {status: prior.status};
      tx.set(ref, {sourceId, targetId: id, sourceOwner: source.ownerId, targetOwner: target.ownerId,
        sourceEpoch: source.contactEpoch, targetEpoch: target.contactEpoch, pairEpoch, status: 'pending', createdAt: this.clock(), sharedFields: []});
      return {status: 'pending'};
    });
  }
  async respond(a: Actor, data: Json) {
    const id = identifier(data.requestId);
    return this.db.runTransaction(async tx => {
      const ref = this.db.doc(`nikahRequests/${id}`), request = (await tx.get(ref)).data();
      if (!request || request.targetOwner !== a.uid) fail('This contact request is unavailable.', 'permission-denied');
      const {source, target, pairEpoch} = await this.contactPair(tx, a, request.sourceId);
      if (source.contactEpoch !== request.targetEpoch || target.contactEpoch !== request.sourceEpoch || pairEpoch !== request.pairEpoch) fail('The request expired after a profile or visibility change.', 'failed-precondition');
      if (request.status !== 'pending') fail('This request has already been answered.', 'failed-precondition');
      const fields = Array.isArray(data.fields) ? [...new Set(data.fields)] : [];
      if (data.accept === true && (!fields.length || fields.some(f => !['phone', 'guardianName', 'guardianPhone'].includes(String(f))))) fail('Choose the contact details you consent to share.');
      const priv = (await tx.get(this.privateRef(request.targetId))).data() ?? {};
      if (data.accept === true && fields.some(f => !priv[String(f)])) fail('Only existing contact details can be shared.');
      tx.update(ref, {status: data.accept === true ? 'accepted' : 'declined', sharedFields: data.accept === true ? fields : [], respondedAt: this.clock()});
      this.audit(tx, a, request.targetId, data.accept === true ? 'acceptContact' : 'declineContact', source.revision);
      return {updated: true};
    });
  }
  async contacts(a: Actor, data: Json) {
    const incoming = data.incoming !== false;
    let query = this.db.collection('nikahRequests').where(incoming ? 'targetOwner' : 'sourceOwner', '==', a.uid).orderBy(FieldPath.documentId());
    if (data.cursor) query = query.startAfter(identifier(data.cursor));
    const snap = await query.limit(pageSize).get(); const items: Json[] = [];
    for (const doc of snap.docs) {
      const item = await this.db.runTransaction(async tx => {
        const request = (await tx.get(doc.ref)).data()!;
        const [s, t, sourcePrivate, targetPrivate] = await tx.getAll(
          this.profile(request.sourceId), this.profile(request.targetId), this.privateRef(request.sourceId), this.privateRef(request.targetId));
        const source = s.data(), target = t.data();
        if (!live(source, sourcePrivate.data()) || !live(target, targetPrivate.data())) return null;
        const block = await tx.get(this.db.doc(`nikahBlocks/${pairKey(source!.ownerId, target!.ownerId)}`));
        if (block.data()?.blockedBy?.length) return null;
        const valid = request.sourceEpoch === source!.contactEpoch && request.targetEpoch === target!.contactEpoch && request.pairEpoch === (block.data()?.epoch ?? 0);
        return {requestId: doc.id, profileId: incoming ? request.sourceId : request.targetId,
          displayName: (incoming ? source : target)!.publicData.displayName, status: valid ? request.status : 'expired', incoming};
      }); if (item) items.push(item);
    }
    return {items, nextCursor: snap.size === pageSize ? snap.docs.at(-1)!.id : null};
  }
  async contactRead(a: Actor, requestId: string) {
    const id = identifier(requestId);
    return this.db.runTransaction(async tx => {
      const request = (await tx.get(this.db.doc(`nikahRequests/${id}`))).data();
      if (!request || request.sourceOwner !== a.uid || request.status !== 'accepted') fail('Contact has not been shared with you.', 'permission-denied');
      const {source, target, pairEpoch} = await this.contactPair(tx, a, request.targetId);
      if (request.sourceEpoch !== source.contactEpoch || request.targetEpoch !== target.contactEpoch || request.pairEpoch !== pairEpoch) fail('Contact permission has expired.', 'permission-denied');
      const priv = (await tx.get(this.privateRef(request.targetId))).data()!;
      const details: Json = {}; for (const key of request.sharedFields) details[key] = priv[key];
      return {details};
    });
  }
  async block(a: Actor, data: Json) {
    const id = identifier(data.profileId);
    return this.db.runTransaction(async tx => {
      const target = (await tx.get(this.profile(id))).data();
      if (!target || (data.blocked !== false && target.deleted)) fail('This profile is unavailable.', 'not-found');
      if (target.ownerId === a.uid) fail('Choose another profile.');
      const pairRef = this.db.doc(`nikahBlocks/${pairKey(a.uid, target.ownerId)}`), pair = (await tx.get(pairRef)).data();
      const blockedBy: string[] = pair?.blockedBy ?? [];
      const next = data.blocked === false ? blockedBy.filter(x => x !== a.uid) : [...new Set([...blockedBy, a.uid])];
      tx.set(pairRef, {blockedBy: next, epoch: (pair?.epoch ?? 0) + 1});
      const myBlock = this.db.doc(`nikahUserBlocks/${a.uid}/profiles/${id}`);
      if (data.blocked === false) tx.delete(myBlock); else tx.set(myBlock, {profileId: id});
      return {updated: true};
    });
  }
  async blocks(a: Actor, data: Json) {
    let query = this.db.collection(`nikahUserBlocks/${a.uid}/profiles`).orderBy(FieldPath.documentId());
    if (data.cursor) query = query.startAfter(identifier(data.cursor));
    const snap = await query.limit(pageSize).get();
    return {items: snap.docs.map(d => ({profileId: d.id})), nextCursor: snap.size === pageSize ? snap.docs.at(-1)!.id : null};
  }
  async report(a: Actor, data: Json) {
    const id = identifier(data.profileId), reason = string(data.reason, 1000, true);
    await this.detail(a, id);
    await this.db.doc(`nikahReports/${pairKey(a.uid, id)}`).set({reporterId: a.uid, profileId: id, reason, status: 'open', createdAt: this.clock()});
    return {reported: true};
  }
  async reports(a: Actor, data: Json) {
    this.admin(a); let query = this.db.collection('nikahReports').where('status', '==', 'open').orderBy(FieldPath.documentId());
    if (data.cursor) query = query.startAfter(identifier(data.cursor));
    const snap = await query.limit(pageSize).get();
    return {items: snap.docs.map(d => ({...d.data(), reportId: d.id})), nextCursor: snap.size === pageSize ? snap.docs.at(-1)!.id : null};
  }
  async resolveReport(a: Actor, data: Json) {
    this.admin(a); const reason = string(data.reason, 1000, true), ref = this.db.doc(`nikahReports/${identifier(data.reportId)}`);
    await this.db.runTransaction(async tx => {const report = (await tx.get(ref)).data(); if (!report) fail('Report not found.', 'not-found');
      tx.update(ref, {status: 'resolved', resolvedBy: a.uid, resolvedAt: this.clock(), resolution: reason});
      this.audit(tx, a, report.profileId, 'resolveReport', 0, reason);});
    return {updated: true};
  }
  async auditEvents(a: Actor, data: Json) {
    this.admin(a);
    let query = this.db.collection('nikahAudit').where('profileId', '==', identifier(data.profileId)).orderBy(FieldPath.documentId());
    if (data.cursor) query = query.startAfter(identifier(data.cursor));
    const snap = await query.limit(pageSize).get();
    return {items: snap.docs.map(d => ({eventId: d.id, ...d.data()})), nextCursor: snap.size === pageSize ? snap.docs.at(-1)!.id : null};
  }
  async execute(a: Actor, data: Json): Promise<any> {
    if (a.khadim && !a.admin) fail('Use a verified visitor account for Nikah.', 'permission-denied');
    // A hidden button alone must not allow early registration through the callable.
    if (!a.admin && (await this.db.doc('settings/nikah').get()).data()?.enabled !== true) {
      fail('The Nikah feature is coming soon. Profile registration and browsing are not available yet.', 'failed-precondition');
    }
    switch (data.operation) {
      case 'audit': return this.auditEvents(a, data);
      case 'mine': return this.mine(a);
      case 'save': return this.save(a, data);
      case 'review': return this.review(a, identifier(data.profileId));
      case 'moderate': return this.moderate(a, data);
      case 'activity': return this.activity(a, data);
      case 'photoSave': return this.photoSave(a, data);
      case 'photo': return this.detail(a, identifier(data.profileId), true);
      case 'detail': return this.detail(a, identifier(data.profileId));
      case 'browse': return this.browse(a, data);
      case 'dashboard': return this.dashboard(a);
      case 'queue': return this.adminQueue(a, data);
      case 'requestContact': return this.requestContact(a, identifier(data.profileId));
      case 'respond': return this.respond(a, data);
      case 'contacts': return this.contacts(a, data);
      case 'contactRead': return this.contactRead(a, identifier(data.requestId));
      case 'block': return this.block(a, data);
      case 'blocks': return this.blocks(a, data);
      case 'report': return this.report(a, data);
      case 'reports': return this.reports(a, data);
      case 'resolveReport': return this.resolveReport(a, data);
      default: return fail('Unknown Nikah operation.');
    }
  }
}
