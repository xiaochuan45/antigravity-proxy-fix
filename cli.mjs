#!/usr/bin/env node

import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { diagnose } from './diagnose.mjs';

const usage = [
  'antigravity-proxy-fix install [--proxy http://127.0.0.1:10808]',
  'antigravity-proxy-fix status',
  'antigravity-proxy-fix diagnose',
  'antigravity-proxy-fix uninstall',
].join('\n');

function main() {
  const { values, positionals } = parseArgs({
    allowPositionals: true,
    options: { help: { type: 'boolean', short: 'h' }, proxy: { type: 'string' } },
  });

  if (values.help || (!positionals.length && values.proxy === undefined)) {
    console.log(usage);
    return 0;
  }

  const [action] = positionals;
  if (positionals.length !== 1 || !['install', 'status', 'diagnose', 'uninstall'].includes(action)) {
    throw new Error('Choose one command: install, status, diagnose, or uninstall.');
  }
  if (values.proxy !== undefined && (action !== 'install' || !values.proxy)) {
    throw new Error('--proxy requires a nonempty value and the install command.');
  }
  if (process.platform !== 'win32') {
    throw new Error('This command requires Windows.');
  }

  if (action === 'diagnose') {
    console.log(diagnose());
    return 0;
  }

  const powershell = join(
    process.env.SystemRoot || 'C:\\Windows',
    'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe',
  );
  const script = fileURLToPath(new URL('./windows.ps1', import.meta.url));
  const args = ['-NoProfile', '-NonInteractive', '-File', script, '-Action', action];
  if (values.proxy !== undefined) args.push('-Proxy', values.proxy);

  const result = spawnSync(powershell, args, { stdio: 'inherit' });
  if (result.error) throw result.error;
  return result.status ?? 1;
}

try {
  process.exitCode = main();
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
