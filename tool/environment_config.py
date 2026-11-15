"""Validate public Firebase build settings before writing generated files."""
import re

PRODUCTION_PROJECT = 'keekot-thangal-booking'
STAGING_ORIGIN = 'https://staging.keekkottbungalow.com'
WEB_KEYS = {
    'apiKey': 'FIREBASE_API_KEY',
    'appId': 'FIREBASE_APP_ID',
    'messagingSenderId': 'FIREBASE_MESSAGING_SENDER_ID',
    'projectId': 'FIREBASE_PROJECT_ID',
    'authDomain': 'FIREBASE_AUTH_DOMAIN',
    'storageBucket': 'FIREBASE_STORAGE_BUCKET',
}


def required_text(data, key):
    value = data.get(key)
    if (not isinstance(value, str) or not value.strip()
            or value != value.strip() or value.startswith('REPLACE_')):
        raise ValueError(f'Provide a real {key} before building.')
    return value


def validate_config(data, expected_environment=None, expected_project=None):
    if not isinstance(data, dict):
        raise ValueError('Configuration must be a JSON object.')
    environment = data.get('ENVIRONMENT')
    if environment not in ('development', 'staging', 'production'):
        raise ValueError('Invalid ENVIRONMENT.')
    if expected_environment and environment != expected_environment:
        raise ValueError(f'Expected {expected_environment} configuration.')
    if type(data.get('USE_EMULATORS')) is not bool:
        raise ValueError('USE_EMULATORS must be a JSON boolean.')
    for key in WEB_KEYS.values():
        required_text(data, key)
    project = data['FIREBASE_PROJECT_ID']
    if expected_project is not None and project != expected_project:
        raise ValueError('Firebase project does not match the pinned staging project.')
    if environment != 'development':
        if data['USE_EMULATORS'] or project.startswith('demo-'):
            raise ValueError('Hosted builds require a real project and emulators disabled.')
        required_text(data, 'APP_CHECK_SITE_KEY')
        required_text(data, 'VAPID_KEY')
    if environment == 'staging':
        if project == PRODUCTION_PROJECT or not re.fullmatch(r'[a-z][a-z0-9-]{4,28}[a-z0-9]', project):
            raise ValueError('Staging requires a separate, valid Firebase project ID.')
        if data['FIREBASE_AUTH_DOMAIN'] != f'{project}.firebaseapp.com':
            raise ValueError('Staging Auth domain must belong to the staging project.')
        if data['FIREBASE_STORAGE_BUCKET'] not in (
                f'{project}.appspot.com', f'{project}.firebasestorage.app'):
            raise ValueError('Staging Storage bucket must belong to the staging project.')
        sender = data['FIREBASE_MESSAGING_SENDER_ID']
        if not sender.isdigit() or not re.fullmatch(rf'1:{sender}:web:[0-9a-f]+', data['FIREBASE_APP_ID']):
            raise ValueError('Staging web app ID must match its messaging sender ID.')
        if data.get('FUNCTIONS_REGION') != 'asia-south1':
            raise ValueError('FUNCTIONS_REGION must match the deployed asia-south1 backend.')
        if data.get('ENABLE_ANALYTICS') is not False:
            raise ValueError('Staging analytics must be disabled.')
    return data
