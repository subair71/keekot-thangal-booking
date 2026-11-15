#!/usr/bin/env python3
"""Generate public web SDK config. Never use this for credentials or private keys."""
import argparse
import json
from pathlib import Path
from environment_config import WEB_KEYS, validate_config


def configure(config_path, root):
    data = validate_config(json.loads(Path(config_path).read_text()))
    config = {key: data[value] for key, value in WEB_KEYS.items()}
    (root / 'web/firebase-config.js').write_text(
        'self.KEEKOT_FIREBASE_CONFIG = ' + json.dumps(config) + ';\n' +
        'self.KEEKOT_USE_EMULATORS = ' + json.dumps(data['USE_EMULATORS']) + ';\n')
    print('Public web configuration generated for', data['ENVIRONMENT'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('config', help='A dart-define JSON file for this environment')
    args = parser.parse_args()
    try:
        configure(args.config, Path(__file__).resolve().parent.parent)
    except (ValueError, OSError) as error:
        raise SystemExit(str(error)) from error

