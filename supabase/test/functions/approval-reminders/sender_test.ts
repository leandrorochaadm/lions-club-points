import { assertEquals } from 'jsr:@std/assert';

import {
  type DueReminder,
  type ReminderTarget,
  type SenderDeps,
  sendApprovalReminders,
} from '../../../functions/approval-reminders/sender.ts';

const CLUB_A = 'club-a';
const CLUB_B = 'club-b';

function due(clubId: string, attendanceCount: number, requestCount: number, body: string): DueReminder {
  return { club_id: clubId, attendance_count: attendanceCount, request_count: requestCount, body };
}

function target(clubId: string, device: string): ReminderTarget {
  return {
    club_id: clubId,
    endpoint: `https://push.exemplo.test/${device}`,
    p256dh: `p256dh-${device}`,
    auth: `auth-${device}`,
  };
}

interface Push {
  endpoint: string;
  payload: unknown;
}

// Records every call; `failures` maps an endpoint to the error its push throws.
function fakeDeps(clubs: DueReminder[], targets: ReminderTarget[], failures: Record<string, unknown> = {}) {
  const calls = { targetsOf: [] as string[][], pushes: [] as Push[], forgotten: [] as string[] };
  const deps: SenderDeps = {
    claimDue: () => Promise.resolve(clubs),
    targetsOf: (clubIds) => {
      calls.targetsOf.push(clubIds);
      return Promise.resolve(targets.filter((t) => clubIds.includes(t.club_id)));
    },
    forget: (endpoint) => {
      calls.forgotten.push(endpoint);
      return Promise.resolve();
    },
    push: (to, payload) => {
      calls.pushes.push({ endpoint: to.endpoint, payload: JSON.parse(payload) });
      return to.endpoint in failures ? Promise.reject(failures[to.endpoint]) : Promise.resolve();
    },
  };
  return { deps, calls };
}

function byEndpoint(pushes: Push[]): Push[] {
  return [...pushes].sort((a, b) => a.endpoint.localeCompare(b.endpoint));
}

function pushError(statusCode: number): Error {
  return Object.assign(new Error('push failed'), { statusCode });
}

// Keeps the failure log of the sender out of the test output.
async function silencingErrors<T>(run: () => Promise<T>): Promise<T> {
  const original = console.error;
  console.error = () => {};
  try {
    return await run();
  } finally {
    console.error = original;
  }
}

// REQ-039: 1 due club "25 presenças para aprovar" with 2 subscriptions: 1 reminder per phone, not 25
Deno.test('sends one reminder per subscription with the claimed body', async () => {
  const { deps, calls } = fakeDeps(
    [due(CLUB_A, 25, 0, '25 presenças para aprovar')],
    [target(CLUB_A, 'a1'), target(CLUB_A, 'a2')],
  );

  const summary = await sendApprovalReminders(deps);

  const payload = { title: 'Lions Pontos', body: '25 presenças para aprovar', url: '/clube/aprovacoes' };
  assertEquals(byEndpoint(calls.pushes), [
    { endpoint: 'https://push.exemplo.test/a1', payload },
    { endpoint: 'https://push.exemplo.test/a2', payload },
  ]);
  assertEquals(calls.targetsOf, [[CLUB_A]]);
  assertEquals(calls.forgotten, []);
  assertEquals(summary, { clubs: 1, sent: 2, forgotten: 0, failed: 0 });
});

// REQ-039: 2 due clubs: each phone receives the text of its own club
Deno.test('sends each club its own body', async () => {
  const { deps, calls } = fakeDeps(
    [due(CLUB_A, 25, 2, '25 presenças e 2 cadastros para aprovar'), due(CLUB_B, 5, 0, '5 presenças para aprovar')],
    [target(CLUB_B, 'b1'), target(CLUB_A, 'a1')],
  );

  const summary = await sendApprovalReminders(deps);

  assertEquals(byEndpoint(calls.pushes), [
    {
      endpoint: 'https://push.exemplo.test/a1',
      payload: { title: 'Lions Pontos', body: '25 presenças e 2 cadastros para aprovar', url: '/clube/aprovacoes' },
    },
    {
      endpoint: 'https://push.exemplo.test/b1',
      payload: { title: 'Lions Pontos', body: '5 presenças para aprovar', url: '/clube/aprovacoes' },
    },
  ]);
  assertEquals(summary, { clubs: 2, sent: 2, forgotten: 0, failed: 0 });
});

// REQ-039: no due club (nothing pending or not the time yet): 0 reminders
Deno.test('sends nothing when no club is due', async () => {
  const { deps, calls } = fakeDeps([], [target(CLUB_A, 'a1')]);

  const summary = await sendApprovalReminders(deps);

  assertEquals(calls.targetsOf, []);
  assertEquals(calls.pushes, []);
  assertEquals(calls.forgotten, []);
  assertEquals(summary, { clubs: 0, sent: 0, forgotten: 0, failed: 0 });
});

// REQ-039: an expired subscription (404 or 410) is forgotten and the other phones still receive the reminder
Deno.test('forgets the subscription when the push service answers gone', async () => {
  const { deps, calls } = fakeDeps(
    [due(CLUB_A, 25, 0, '25 presenças para aprovar')],
    [target(CLUB_A, 'gone-404'), target(CLUB_A, 'gone-410'), target(CLUB_A, 'alive')],
    {
      'https://push.exemplo.test/gone-404': pushError(404),
      'https://push.exemplo.test/gone-410': pushError(410),
    },
  );

  const summary = await silencingErrors(() => sendApprovalReminders(deps));

  assertEquals([...calls.forgotten].sort(), [
    'https://push.exemplo.test/gone-404',
    'https://push.exemplo.test/gone-410',
  ]);
  assertEquals(calls.pushes.length, 3);
  assertEquals(summary, { clubs: 1, sent: 1, forgotten: 2, failed: 0 });
});

// REQ-039: a technical error of the push service (500, network) keeps the subscription and the other deliveries
Deno.test('keeps the subscription and the other deliveries when a push fails', async () => {
  const { deps, calls } = fakeDeps(
    [due(CLUB_A, 25, 0, '25 presenças para aprovar')],
    [target(CLUB_A, 'server-error'), target(CLUB_A, 'network-error'), target(CLUB_A, 'alive')],
    {
      'https://push.exemplo.test/server-error': pushError(500),
      'https://push.exemplo.test/network-error': new TypeError('network error'),
    },
  );

  const summary = await silencingErrors(() => sendApprovalReminders(deps));

  assertEquals(calls.forgotten, []);
  assertEquals(calls.pushes.length, 3);
  assertEquals(summary, { clubs: 1, sent: 1, forgotten: 0, failed: 2 });
});
