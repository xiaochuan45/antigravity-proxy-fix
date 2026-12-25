import assert from 'node:assert/strict';
import test from 'node:test';
import { summarize } from './diagnose.mjs';

test('shows transitions without leaking log content or claiming success', () => {
  const report = summarize([
    'PERMISSION_DENIED (code 403): Detected location: XX.',
    '"reason": "UNSUPPORTED_LOCATION"',
    'HTTP 503: No capacity available for model private-model',
    'streamGenerateContent?token=private Trace: private ResponseID: private',
  ].join('\r\n'));
  assert.match(report, /Location restriction.*\nModel capacity.*\nGeneration response ID/);
  assert.equal(report.split('\n').length, 4);
  assert.doesNotMatch(report, /private|XX|success/i);
});

test('generic codes alone do not identify the cause', () => {
  assert.match(summarize('HTTP 403\nHTTP 503'), /No recognized signal/);
  assert.match(summarize('proxyconnect tcp: connection refused'), /Connection problem/);
});
