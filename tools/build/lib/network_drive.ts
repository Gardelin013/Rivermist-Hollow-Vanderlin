import fs from 'node:fs';
import path from 'node:path';

/**
 * Bun resolves a mapped network drive to its UNC path, and cmd.exe and Bun's bin
 * shims fail in UNC folders. Uses the launch folder's drive form of the root instead.
 */
export function preferMappedDrive(fromDir: string) {
  const root = process.cwd();
  if (!root.startsWith('\\\\')) {
    return;
  }
  const realRoot = fs.realpathSync.native(root).toLowerCase();
  for (let dir = fromDir; ; dir = path.dirname(dir)) {
    try {
      if (fs.realpathSync.native(dir).toLowerCase() === realRoot) {
        process.chdir(dir);
        return;
      }
    } catch {
      // Unreadable folders cannot be the root; keep walking up.
    }
    if (path.dirname(dir) === dir) {
      return;
    }
  }
}
