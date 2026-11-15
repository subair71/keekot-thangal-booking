#!/usr/bin/env python3
"""Check staging deployment locally; pass --deploy to deploy its backend only."""
import argparse
import json
import subprocess
from pathlib import Path
from environment_config import STAGING_ORIGIN, validate_config


def prepare_backend(root, config_path, project):
    data = validate_config(json.loads(config_path.read_text()), 'staging', project)
    if (root / 'functions/.env').exists():
        raise ValueError('Remove shared functions/.env before staging deployment; use project-specific files.')
    contents = (f'APP_ENVIRONMENT=staging\nSTAGING_FIREBASE_PROJECT_ID={project}\n'
                f'APP_ORIGIN={STAGING_ORIGIN}\n')
    path = root / 'functions' / f'.env.{data["FIREBASE_PROJECT_ID"]}'
    if path.exists() and path.read_text() != contents:
        raise ValueError('Existing staging backend environment differs; review it instead of overwriting it.')
    return path, contents


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--project', required=True, help='Exact newly created staging Firebase project ID')
    parser.add_argument('--config', default='config/staging.json')
    parser.add_argument('--deploy', action='store_true')
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    branch = subprocess.check_output(['git', 'branch', '--show-current'], cwd=root, text=True).strip()
    if branch != 'staging':
        raise ValueError('Check out the staging branch before deploying its backend.')
    path, contents = prepare_backend(root, root / args.config, args.project)
    print(f'Validated isolated staging backend: {args.project}')
    print(f'Website: {STAGING_ORIGIN}')
    print('Resources: Firestore rules/indexes, Storage rules, Cloud Functions. No production data import.')
    if not args.deploy:
        print('Check only. Add --deploy after Firebase setup and account authentication.')
        return
    cli = root / 'functions/node_modules/firebase-tools/lib/bin/firebase.js'
    if not cli.exists():
        raise ValueError('Run npm ci --prefix functions before deploying.')
    path.write_text(contents)
    subprocess.run(['node', str(cli), 'deploy', '--project', args.project,
                    '--only', 'firestore,storage,functions', '--non-interactive'], cwd=root, check=True)


if __name__ == '__main__':
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from error
