import {test} from 'node:test';
import assert from 'node:assert/strict';
import {Firestore} from 'firebase-admin/firestore';
import {applicationOrigin, assertBackendEnvironment, stagingOrigin} from '../src/environment.js';
import {getTwilioConfig, sendTwilioSms, formatBookingSmsText} from '../src/twilio_sms.js';
import {pushWebOptions} from '../src/notifications.js';
import {submitContact} from '../src/contact.js';

const staging = {
  APP_ENVIRONMENT: 'staging',
  STAGING_FIREBASE_PROJECT_ID: 'keekkott-test-staging',
  GCLOUD_PROJECT: 'keekkott-test-staging',
  APP_ORIGIN: stagingOrigin,
};

test('staging backend rejects production, missing and mismatched projects', () => {
  assert.doesNotThrow(() => assertBackendEnvironment(staging));
  for (const project of ['', 'keekot-thangal-booking', 'another-project']) {
    assert.throws(() => assertBackendEnvironment({...staging, GCLOUD_PROJECT: project}));
  }
  assert.throws(() => assertBackendEnvironment({...staging, STAGING_FIREBASE_PROJECT_ID: ''}));
});

test('staging links fail closed without the correct origin', () => {
  assert.equal(applicationOrigin(undefined, staging), stagingOrigin + '/');
  for (const APP_ORIGIN of ['', 'https://www.keekkottbungalow.com', 'https://staging.keekkottbungalow.com.evil.test']) {
    assert.throws(() => applicationOrigin(undefined, {...staging, APP_ORIGIN}));
  }
  assert.throws(() => applicationOrigin('https://www.keekkottbungalow.com', staging));
  assert.equal(applicationOrigin(undefined, {}), 'https://www.keekkottbungalow.com/');
});

test('staging SMS and email stop before network, secrets or database access', async () => {
  const previous = {...process.env};
  Object.assign(process.env, staging);
  try {
    assert.equal(await getTwilioConfig({} as Firestore), null);
    const result = await sendTwilioSms({accountSid: 'test', authToken: 'test', fromPhone: 'test'}, 'test', 'test');
    assert.equal(result.success, false);
    await assert.rejects(submitContact.run({data: {}} as any), /disabled in staging/);
    const link = pushWebOptions('test-notice', 'test-booking').fcmOptions.link;
    assert.equal(new URL(link).origin, stagingOrigin);
    const sms = formatBookingSmsText({
      visitorName: 'Test', bookingReference: 'TEST', visitDate: '2030-01-01',
      startTime: '09:00', endTime: '09:12', visitorCount: 1, passViewToken: 'test-token',
    });
    assert.ok(sms.includes(stagingOrigin + '/#/pass/test-token'));
    assert.ok(!sms.includes('www.keekkottbungalow.com'));
  } finally {
    for (const key of Object.keys(staging)) {
      if (previous[key] === undefined) delete process.env[key];
      else process.env[key] = previous[key];
    }
  }
});
