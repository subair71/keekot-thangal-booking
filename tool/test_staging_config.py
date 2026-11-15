import json
import tempfile
import unittest
from pathlib import Path
from environment_config import PRODUCTION_PROJECT, STAGING_ORIGIN, validate_config
from configure_web import configure
from prepare_amplify_staging import prepare
from deploy_staging import prepare_backend

VALID = {
    'ENVIRONMENT': 'staging', 'USE_EMULATORS': False,
    'FIREBASE_API_KEY': 'test-public-api-key',
    'FIREBASE_APP_ID': '1:123456789:web:abcdef',
    'FIREBASE_MESSAGING_SENDER_ID': '123456789',
    'FIREBASE_PROJECT_ID': 'keekkott-test-staging',
    'FIREBASE_AUTH_DOMAIN': 'keekkott-test-staging.firebaseapp.com',
    'FIREBASE_STORAGE_BUCKET': 'keekkott-test-staging.firebasestorage.app',
    'FUNCTIONS_REGION': 'asia-south1',
    'VAPID_KEY': 'test-public-vapid', 'APP_CHECK_SITE_KEY': 'test-public-appcheck',
    'ENABLE_ANALYTICS': False,
}


class StagingConfigTests(unittest.TestCase):
    def test_valid_staging(self):
        self.assertEqual(validate_config(VALID), VALID)

    def test_legacy_staging_bucket(self):
        data = dict(VALID, FIREBASE_STORAGE_BUCKET='keekkott-test-staging.appspot.com')
        self.assertEqual(validate_config(data), data)

    def test_rejects_cross_environment_and_incomplete_settings(self):
        invalid = {
            'ENVIRONMENT': ['production', 'development', 'other'],
            'USE_EMULATORS': [True, 'false', None, 0],
            'FIREBASE_PROJECT_ID': [PRODUCTION_PROJECT, 'demo-staging', '../unsafe', '', 'REPLACE_VALUE'],
            'FIREBASE_AUTH_DOMAIN': [f'{PRODUCTION_PROJECT}.firebaseapp.com', 'custom.example.com'],
            'FIREBASE_STORAGE_BUCKET': [f'{PRODUCTION_PROJECT}.appspot.com', 'gs://keekkott-test-staging.firebasestorage.app'],
            'FIREBASE_APP_ID': ['1:999:web:abcdef', 'REPLACE_VALUE'],
            'FIREBASE_MESSAGING_SENDER_ID': ['invalid', '999'],
            'FIREBASE_API_KEY': ['', 'REPLACE_WITH_PROJECT_VALUE'],
            'APP_CHECK_SITE_KEY': ['', 'REPLACE_WITH_PROJECT_VALUE'],
            'VAPID_KEY': ['', 'REPLACE_WITH_PROJECT_VALUE'],
            'FUNCTIONS_REGION': ['us-central1'],
            'ENABLE_ANALYTICS': [True, 'false', None],
        }
        for key, values in invalid.items():
            for value in values:
                with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                    validate_config(dict(VALID, **{key: value}), 'staging')

    def test_development_emulators_still_work(self):
        root = Path(__file__).resolve().parent.parent
        data = json.loads((root / 'config/development.json').read_text())
        self.assertEqual(validate_config(data), data)

    def test_amplify_requires_explicit_staging_overrides(self):
        env = {
            'AWS_BRANCH': 'staging',
            'STAGING_FIREBASE_PROJECT_ID': VALID['FIREBASE_PROJECT_ID'],
            'FIREBASE_STAGING_WEB_CONFIG': json.dumps(VALID),
        }
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for bad in [
                dict(env, AWS_BRANCH='main'),
                dict(env, AWS_BRANCH='feature/preview'),
                dict(env, STAGING_FIREBASE_PROJECT_ID='another-staging'),
                {k: v for k, v in env.items() if k != 'STAGING_FIREBASE_PROJECT_ID'},
                {k: v for k, v in env.items() if k != 'FIREBASE_STAGING_WEB_CONFIG'},
                dict(env, FIREBASE_STAGING_WEB_CONFIG='[]'),
                dict(env, FIREBASE_STAGING_WEB_CONFIG='invalid-json'),
            ]:
                with self.subTest(env=list(bad)), self.assertRaises(ValueError):
                    prepare(bad, root)
                self.assertFalse((root / 'config/staging.json').exists())
            prepare(env, root)
            self.assertEqual(json.loads((root / 'config/staging.json').read_text()), VALID)

    def test_rejected_config_does_not_overwrite_worker(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'web').mkdir()
            worker = root / 'web/firebase-config.js'
            worker.write_text('previous config')
            config = root / 'staging.json'
            config.write_text(json.dumps(dict(VALID, FIREBASE_PROJECT_ID=PRODUCTION_PROJECT)))
            with self.assertRaises(ValueError):
                configure(config, root)
            self.assertEqual(worker.read_text(), 'previous config')
            config.write_text(json.dumps(VALID))
            configure(config, root)
            self.assertIn(VALID['FIREBASE_PROJECT_ID'], worker.read_text())
            self.assertNotIn(PRODUCTION_PROJECT, worker.read_text())

    def test_backend_check_does_not_write_and_requires_matching_project(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'functions').mkdir()
            config = root / 'staging.json'
            config.write_text(json.dumps(VALID))
            with self.assertRaises(ValueError):
                prepare_backend(root, config, PRODUCTION_PROJECT)
            path, contents = prepare_backend(root, config, VALID['FIREBASE_PROJECT_ID'])
            self.assertFalse(path.exists())
            self.assertIn('APP_ENVIRONMENT=staging', contents)
            self.assertIn('APP_ORIGIN=' + STAGING_ORIGIN, contents)
            path.write_text('TWILIO_AUTH_TOKEN=do-not-overwrite')
            with self.assertRaises(ValueError):
                prepare_backend(root, config, VALID['FIREBASE_PROJECT_ID'])
            self.assertEqual(path.read_text(), 'TWILIO_AUTH_TOKEN=do-not-overwrite')

    def test_backend_rejects_shared_environment(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'functions').mkdir()
            (root / 'functions/.env').write_text('APP_ORIGIN=https://www.keekkottbungalow.com')
            config = root / 'staging.json'
            config.write_text(json.dumps(VALID))
            with self.assertRaises(ValueError):
                prepare_backend(root, config, VALID['FIREBASE_PROJECT_ID'])


if __name__ == '__main__':
    unittest.main()
