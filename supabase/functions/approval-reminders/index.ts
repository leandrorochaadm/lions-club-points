// REQ-039: entry point of the Edge Function that delivers the approval reminder.
// Published with `--no-verify-jwt`: it checks the service role key itself,
// because the anon key is public.
import { createClient } from 'npm:@supabase/supabase-js@2';
import webpush from 'npm:web-push@3';

import {
  type DueReminder,
  REMINDER_TTL_SECONDS,
  type ReminderTarget,
  RPC,
  type SenderDeps,
  sendApprovalReminders,
} from './sender.ts';

const ENV = {
  supabaseUrl: 'SUPABASE_URL',
  serviceRoleKey: 'SUPABASE_SERVICE_ROLE_KEY',
  vapidPublicKey: 'VAPID_PUBLIC_KEY',
  vapidPrivateKey: 'VAPID_PRIVATE_KEY',
  vapidSubject: 'VAPID_SUBJECT',
} as const;

type Config = Record<keyof typeof ENV, string>;

function readConfig(): Config {
  const entries = Object.entries(ENV).map(([key, name]) => {
    const value = Deno.env.get(name);
    if (!value) throw new Error(`missing environment variable ${name}`);
    return [key, value];
  });
  return Object.fromEntries(entries) as Config;
}

function senderDeps(config: Config): SenderDeps {
  const client = createClient(config.supabaseUrl, config.serviceRoleKey, { auth: { persistSession: false } });
  webpush.setVapidDetails(config.vapidSubject, config.vapidPublicKey, config.vapidPrivateKey);

  async function call(name: string, args?: Record<string, unknown>): Promise<unknown> {
    const { data, error } = await client.rpc(name, args);
    if (error) throw new Error(`${name}: ${error.message}`);
    return data;
  }

  return {
    claimDue: async () => (await call(RPC.claim) ?? []) as DueReminder[],
    targetsOf: async (clubIds) => (await call(RPC.targets, { p_club_ids: clubIds }) ?? []) as ReminderTarget[],
    forget: async (endpoint) => {
      await call(RPC.forget, { p_endpoint: endpoint });
    },
    push: async ({ endpoint, p256dh, auth }, payload) => {
      await webpush.sendNotification({ endpoint, keys: { p256dh, auth } }, payload, { TTL: REMINDER_TTL_SECONDS });
    },
  };
}

Deno.serve(async (req: Request): Promise<Response> => {
  try {
    const serviceRoleKey = Deno.env.get(ENV.serviceRoleKey);
    // Without the key there is nothing to compare with: `readConfig` reports it.
    if (serviceRoleKey && req.headers.get('Authorization') !== `Bearer ${serviceRoleKey}`) {
      return new Response('unauthorized', { status: 401 });
    }
    return Response.json(await sendApprovalReminders(senderDeps(readConfig())));
  } catch (error) {
    console.error(`approval reminders: ${error instanceof Error ? error.message : 'unknown error'}`);
    return new Response('internal error', { status: 500 });
  }
});
