// REQ-039: delivery of the approval reminder. Who receives it, when and with
// which text are decided by the database; this module only delivers.

export const REMINDER_TITLE = 'Lions Pontos';
export const REMINDER_URL = '/clube/aprovacoes';
export const REMINDER_TTL_SECONDS = 86400;
export const GONE_STATUS_CODES: readonly number[] = [404, 410];
export const RPC = {
  claim: 'claim_due_approval_reminders',
  targets: 'approval_reminder_targets',
  forget: 'forget_push_subscription',
} as const;

export interface DueReminder {
  club_id: string;
  attendance_count: number;
  request_count: number;
  body: string;
}

export interface ReminderTarget {
  club_id: string;
  endpoint: string;
  p256dh: string;
  auth: string;
}

export interface SenderDeps {
  claimDue(): Promise<DueReminder[]>;
  targetsOf(clubIds: string[]): Promise<ReminderTarget[]>;
  forget(endpoint: string): Promise<void>;
  push(target: ReminderTarget, payload: string): Promise<void>;
}

export interface SendSummary {
  clubs: number;
  sent: number;
  forgotten: number;
  failed: number;
}

enum DeliveryOutcome {
  sent = 'sent',
  forgotten = 'forgotten',
  failed = 'failed',
}

export function reminderPayload(body: string): string {
  return JSON.stringify({ title: REMINDER_TITLE, body, url: REMINDER_URL });
}

function statusCodeOf(error: unknown): number | undefined {
  const statusCode = (error as { statusCode?: unknown } | null)?.statusCode;
  return typeof statusCode === 'number' ? statusCode : undefined;
}

// The error itself is never logged: it carries the full endpoint of the device.
function logFailure(step: string, clubId: string, error: unknown): void {
  console.error(`${step} failed for club ${clubId} (status ${statusCodeOf(error) ?? 'unknown'})`);
}

async function deliver(deps: SenderDeps, target: ReminderTarget, payload: string): Promise<DeliveryOutcome> {
  try {
    await deps.push(target, payload);
    return DeliveryOutcome.sent;
  } catch (error) {
    const statusCode = statusCodeOf(error);
    if (statusCode === undefined || !GONE_STATUS_CODES.includes(statusCode)) {
      logFailure('push', target.club_id, error);
      return DeliveryOutcome.failed;
    }
  }
  try {
    await deps.forget(target.endpoint);
    return DeliveryOutcome.forgotten;
  } catch (error) {
    logFailure('forget', target.club_id, error);
    return DeliveryOutcome.failed;
  }
}

export async function sendApprovalReminders(deps: SenderDeps): Promise<SendSummary> {
  const due = await deps.claimDue();
  const summary: SendSummary = { clubs: due.length, sent: 0, forgotten: 0, failed: 0 };
  if (due.length === 0) return summary;

  const bodies = new Map(due.map((reminder) => [reminder.club_id, reminder.body]));
  const targets = await deps.targetsOf([...bodies.keys()]);
  const results = await Promise.allSettled(
    targets.map((target) => deliver(deps, target, reminderPayload(bodies.get(target.club_id)!))),
  );
  for (const result of results) {
    summary[result.status === 'fulfilled' ? result.value : DeliveryOutcome.failed] += 1;
  }
  return summary;
}
