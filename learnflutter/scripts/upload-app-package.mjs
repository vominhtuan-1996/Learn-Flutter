#!/usr/bin/env node

import { existsSync } from 'node:fs';
import { stat } from 'node:fs/promises';
import { basename, resolve } from 'node:path';
import { pushBuild } from './lib/gitStorage.mjs';

const DEFAULT_APPHUB_URL = 'https://nexusapphub.vercel.app';
const PACKAGE_CONFIG = {
  android: { extension: '.apk' },
  ios: { extension: '.ipa' },
};

function usage() {
  return `Nexus AppHub build upload CLI

Usage:
  npm run upload:build -- [options]

Required options (or environment variables):
  --project-id <uuid>       APPHUB_PROJECT_ID
  --file <path>             APP_PACKAGE_PATH
  --platform <android|ios>  APP_PLATFORM
  --version <version>       APP_VERSION
  --build-number <number>   BUILD_NUMBER

Optional:
  --status <value>          APP_STATUS (staging, production, archived; default: staging)
  --release-notes <text>    RELEASE_NOTES
  --uploaded-by <name>      APPHUB_UPLOADED_BY
  --publish                 APPHUB_PUBLISH=true (default: false)
  --apphub-url <url>        APPHUB_URL (default: ${DEFAULT_APPHUB_URL})
  --storage-repo <owner/repo>  GITHUB_STORAGE_REPO (the GitHub storage repository)
  --help

The package is uploaded to the storage repository with the git and gh CLIs (APK as a release
asset, IPA through git push), so gh auth must be able to write there. The API key must be supplied only through APPHUB_UPLOAD_API_KEY.`;
}

function fail(message) {
  throw new Error(`${message}\n\nRun with --help for usage.`);
}

function parseArguments(argv) {
  const flags = new Map();
  const aliases = {
    '--project-id': 'projectId',
    '--file': 'filePath',
    '--platform': 'platform',
    '--version': 'version',
    '--build-number': 'buildNumber',
    '--status': 'status',
    '--release-notes': 'releaseNotes',
    '--uploaded-by': 'uploadedBy',
    '--apphub-url': 'apphubUrl',
    '--storage-repo': 'storageRepo',
  };

  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === '--help' || token === '-h') return { help: true };
    if (token === '--publish') {
      flags.set('publish', true);
      continue;
    }
    const key = aliases[token];
    if (!key) fail(`Unknown option: ${token}`);
    const value = argv[index + 1];
    if (!value || value.startsWith('--')) fail(`Missing value for ${token}`);
    flags.set(key, value);
    index += 1;
  }

  return Object.fromEntries(flags);
}

function environmentValue(cliValue, environmentName, fallback) {
  return cliValue ?? process.env[environmentName] ?? fallback;
}

function parseBoolean(value, name) {
  if (typeof value === 'boolean') return value;
  if (value === 'true') return true;
  if (value === 'false' || value === undefined) return false;
  fail(`${name} must be true or false`);
}

function required(value, optionName) {
  if (typeof value !== 'string' || !value.trim()) fail(`Missing ${optionName}`);
  return value.trim();
}

async function main() {
  const cli = parseArguments(process.argv.slice(2));
  if (cli.help) {
    console.log(usage());
    return;
  }

  const apiKey = required(process.env.APPHUB_UPLOAD_API_KEY, 'APPHUB_UPLOAD_API_KEY environment variable');
  const projectId = required(environmentValue(cli.projectId, 'APPHUB_PROJECT_ID'), '--project-id / APPHUB_PROJECT_ID');
  const packagePath = required(environmentValue(cli.filePath, 'APP_PACKAGE_PATH'), '--file / APP_PACKAGE_PATH');
  const platform = required(environmentValue(cli.platform, 'APP_PLATFORM'), '--platform / APP_PLATFORM');
  const version = required(environmentValue(cli.version, 'APP_VERSION'), '--version / APP_VERSION');
  const buildNumber = Number(required(environmentValue(cli.buildNumber, 'BUILD_NUMBER'), '--build-number / BUILD_NUMBER'));
  const status = environmentValue(cli.status, 'APP_STATUS', 'staging');
  const publish = parseBoolean(cli.publish ?? process.env.APPHUB_PUBLISH, 'APPHUB_PUBLISH');
  const apphubUrl = required(environmentValue(cli.apphubUrl, 'APPHUB_URL', DEFAULT_APPHUB_URL), '--apphub-url / APPHUB_URL').replace(/\/$/, '');
  const storageRepo = required(environmentValue(cli.storageRepo, 'GITHUB_STORAGE_REPO'), '--storage-repo / GITHUB_STORAGE_REPO');
  const releaseNotes = environmentValue(cli.releaseNotes, 'RELEASE_NOTES', 'Uploaded from AppHub CLI');
  const uploadedBy = environmentValue(
    cli.uploadedBy,
    'APPHUB_UPLOADED_BY',
    process.env.GITHUB_ACTOR ?? process.env.GITLAB_USER_LOGIN ?? process.env.CI_PIPELINE_ID,
  );

  if (!(platform in PACKAGE_CONFIG)) fail('--platform / APP_PLATFORM must be android or ios');
  if (!Number.isSafeInteger(buildNumber) || buildNumber < 1) fail('--build-number / BUILD_NUMBER must be a positive integer');
  if (!['staging', 'production', 'archived'].includes(status)) fail('--status / APP_STATUS is invalid');
  if (version.length > 64) fail('--version / APP_VERSION must be at most 64 characters');
  if (releaseNotes && releaseNotes.length > 5000) fail('--release-notes / RELEASE_NOTES must be at most 5000 characters');

  const absolutePath = resolve(packagePath);
  if (!existsSync(absolutePath)) fail(`Package file does not exist: ${packagePath}`);
  const fileName = basename(absolutePath);
  const packageConfig = PACKAGE_CONFIG[platform];
  if (!fileName.toLowerCase().endsWith(packageConfig.extension)) {
    fail(`Package file must end with ${packageConfig.extension} for ${platform}`);
  }

  const packageStats = await stat(absolutePath);
  if (!packageStats.isFile()) fail(`Package path is not a file: ${packagePath}`);

  console.log('Uploading package to GitHub storage...');
  const stored = await pushBuild({ repo: storageRepo, filePath: absolutePath, platform, projectId });

  const response = await fetch(`${apphubUrl}/api/upload`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      projectId,
      platform,
      version,
      buildNumber,
      status,
      releaseNotes: releaseNotes || null,
      fileName,
      publish,
      ...(uploadedBy ? { uploadedBy } : {}),
      storage: stored.storage,
    }),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) fail(result.error ?? `AppHub returned HTTP ${response.status}`);

  console.log(
    JSON.stringify(
      { success: true, projectId, platform, version, buildNumber, published: publish, storageKey: stored.storageKey },
      null,
      2,
    ),
  );
}

main().catch((error) => {
  console.error(`AppHub upload failed: ${error instanceof Error ? error.message : String(error)}`);
  process.exitCode = 1;
});
