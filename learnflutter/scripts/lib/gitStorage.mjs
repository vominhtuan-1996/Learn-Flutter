// Stores a build in the GitHub storage repo with the git/gh CLI (uses the local credentials).
// - APK: one release asset `app.apk` on tag `builds-<projectId>-<uuid>` (up to 2 GB, no chunking).
// - IPA: orphan branch `builds/<projectId>/<uuid>` with a single `app.ipa` (git rejects files over
//   100 MB), served through raw.githubusercontent.com.
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { copyFile, mkdir, mkdtemp, rm, stat, symlink } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

// APPHUB_GH_TOKEN wins over a personal GH_TOKEN / gh login, so shared storage access never collides with them.
if (process.env.APPHUB_GH_TOKEN) process.env.GH_TOKEN = process.env.APPHUB_GH_TOKEN;

const MAX_IPA_SIZE = 100 * 1024 * 1024;
const MAX_RELEASE_ASSET_SIZE = 2 * 1024 * 1024 * 1024;

function git(cwd, ...args) {
  return execFileSync('git', args, { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'] }).trim();
}

const mb = (size) => Math.round((size / (1024 * 1024)) * 100) / 100;

async function publishApk({ repo, filePath, projectId }) {
  const { size } = await stat(filePath);
  if (size > MAX_RELEASE_ASSET_SIZE) throw new Error('APK vượt giới hạn 2 GB của GitHub release.');
  const root = await mkdtemp(join(tmpdir(), 'apphub-release-'));
  try {
    // The asset name is the file name; always publish it as app.apk.
    const asset = join(root, 'app.apk');
    await symlink(filePath, asset);
    const tag = `builds-${projectId}-${randomUUID()}`;
    execFileSync(
      'gh',
      ['release', 'create', tag, asset, '--repo', repo, '--target', 'main', '--title', tag, '--notes', 'Nexus AppHub build'],
      { stdio: ['ignore', 'inherit', 'inherit'] },
    );
    return {
      storageKey: tag,
      storage: { tag },
      sizeMb: mb(size),
      fileUrl: `https://github.com/${repo}/releases/download/${tag}/app.apk`,
      fileParts: [],
    };
  } finally {
    await rm(root, { recursive: true, force: true });
  }
}

async function pushIpa({ repo, filePath, projectId }) {
  const { size } = await stat(filePath);
  if (size > MAX_IPA_SIZE) {
    throw new Error(`IPA ${Math.round(size / 1048576)} MB vượt giới hạn 100 MB của GitHub.`);
  }
  const root = await mkdtemp(join(tmpdir(), 'apphub-git-'));
  const work = join(root, 'repo');
  try {
    await mkdir(work);
    await copyFile(filePath, join(work, 'app.ipa'));
    const branch = `builds/${projectId}/${randomUUID()}`;
    git(work, 'init', '-q', '-b', branch);
    git(work, 'add', '.');
    git(work, '-c', 'user.name=AppHub', '-c', 'user.email=apphub@localhost', 'commit', '-q', '-m', `Build ${branch}`);
    git(
      work,
      // `credential.helper=` (rỗng) xoá danh sách helper kế thừa (vd osxkeychain của macOS, đang giữ tài khoản
      // GitHub cá nhân) — nếu không, git hỏi helper đó trước và push bằng sai tài khoản (403 "denied to <user>")
      // thay vì GH_TOKEN/gh của repo storage.
      '-c', 'credential.helper=',
      '-c', 'credential.helper=!gh auth git-credential',
      '-c', 'http.postBuffer=524288000',
      'push', '-q', `https://github.com/${repo}.git`, `HEAD:refs/heads/${branch}`,
    );
    const commit = git(work, 'rev-parse', 'HEAD');
    return {
      storageKey: branch,
      storage: { branch, commit },
      sizeMb: mb(size),
      fileUrl: `https://raw.githubusercontent.com/${repo}/${commit}/app.ipa`,
      fileParts: [],
    };
  } finally {
    await rm(root, { recursive: true, force: true });
  }
}

export function pushBuild({ repo, filePath, platform, projectId }) {
  return (platform === 'android' ? publishApk : pushIpa)({ repo, filePath, projectId });
}
