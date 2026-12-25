import { closeSync, fstatSync, openSync, readSync } from 'node:fs';
import { join } from 'node:path';

// Only report fixed labels. Logs can contain prompts, URLs and identifiers.
export function summarize(tail) {
  const events = [];
  for (const line of tail.split(/\r?\n/)) {
    let label;
    if (/UNSUPPORTED_LOCATION|Detected location: [A-Z]{2}\b|not currently available in your location/i.test(line)) {
      label = 'Location restriction: check account eligibility and the actual service route.';
    } else if (/No capacity available for model/i.test(line)) {
      label = 'Model capacity unavailable: wait for retry or select another model.';
    } else if (/streamGenerateContent.*\bResponseID:\s*\S+/.test(line)) {
      label = 'Generation response ID observed: confirm the reply in the app.';
    } else if (/proxyconnect tcp|ECONNREFUSED|connectex:.*actively refused/i.test(line)) {
      label = 'Connection problem: check the listener and proxy settings.';
    }
    if (label && label !== events.at(-1)) events.push(label);
  }
  return events.length
    ? ['Recent log signals (oldest first, possibly from different requests):', ...events.slice(-5)].join('\n')
    : 'No recognized signal in the log tail. Check the latest request in Antigravity.';
}

export function diagnose(root = process.env.APPDATA) {
  if (!root) return 'APPDATA is not set.';
  let fd;
  try {
    fd = openSync(join(root, 'Antigravity', 'logs', 'language_server.log'), 'r');
    const size = fstatSync(fd).size;
    const buffer = Buffer.alloc(Math.min(size, 256 * 1024));
    const count = readSync(fd, buffer, 0, buffer.length, size - buffer.length);
    return summarize(buffer.toString('utf8', 0, count));
  } catch (error) {
    if (error.code === 'ENOENT') return 'No language server log found. Start Antigravity and retry.';
    throw new Error('Cannot read the language server log (' + error.code + ').');
  } finally {
    if (fd !== undefined) closeSync(fd);
  }
}
