const productionProject = 'keekot-thangal-booking';
export const stagingOrigin = 'https://staging.keekkottbungalow.com';

export function isStaging(env = process.env): boolean {
  return env.APP_ENVIRONMENT === 'staging';
}

export function assertBackendEnvironment(env = process.env): void {
  if (!isStaging(env)) return;
  const project = env.GCLOUD_PROJECT || env.GOOGLE_CLOUD_PROJECT;
  if (!project || project === productionProject || project !== env.STAGING_FIREBASE_PROJECT_ID) {
    throw new Error('Staging backend must run in its pinned, separate Firebase project.');
  }
  applicationOrigin(undefined, env);
}

export function applicationOrigin(override?: string, env = process.env): string {
  const origin = override || env.APP_ORIGIN;
  if (isStaging(env)) {
    if (origin !== stagingOrigin && origin !== stagingOrigin + '/') {
      throw new Error('Staging notification links must use the staging website.');
    }
    return stagingOrigin + '/';
  }
  return origin || 'https://www.keekkottbungalow.com/';
}
