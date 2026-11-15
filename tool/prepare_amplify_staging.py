#!/usr/bin/env python3
"""Use only explicit staging overrides; never inherit production web config."""
import json
import os
from pathlib import Path
from environment_config import required_text, validate_config


def prepare(environment, root):
    if environment.get('AWS_BRANCH') != 'staging':
        raise ValueError('This Amplify build configuration is staging-only.')
    project = required_text(environment, 'STAGING_FIREBASE_PROJECT_ID')
    raw = required_text(environment, 'FIREBASE_STAGING_WEB_CONFIG')
    data = validate_config(json.loads(raw), 'staging', project)
    (root / 'config').mkdir(exist_ok=True)
    (root / 'config/staging.json').write_text(json.dumps(data, indent=2) + '\n')


if __name__ == '__main__':
    try:
        prepare(os.environ, Path(__file__).resolve().parent.parent)
    except (ValueError, OSError) as error:
        raise SystemExit(str(error)) from error
