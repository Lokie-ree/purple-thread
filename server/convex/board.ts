import { mutationGeneric, queryGeneric } from "convex/server";
import type { DataModelFromSchemaDefinition, GenericMutationCtx, GenericQueryCtx, MutationBuilder, QueryBuilder } from "convex/server";
import { v } from "convex/values";
import type schema from "./schema.ts";

// The whole leaderboard: read a board, join one, and send a better score.
// The game calls these over plain HTTP (scripts/board.gd), so this is the only code that runs on Convex.

type Data = DataModelFromSchemaDefinition<typeof schema>;
const query = queryGeneric as QueryBuilder<Data, "public">;
const mutation = mutationGeneric as MutationBuilder<Data, "public">;

const MOST_PLAYERS = 100;
const MOST_DEVICES = 20;
const NAME = /^[A-Z0-9.'&!-]+( [A-Z0-9.'&!-]+)*$/;
const GROUP = /^[A-Z0-9]{3,12}$/;

const run = { score: v.number(), wave: v.number(), seconds: v.number() };
type Run = { score: number; wave: number; seconds: number };

const whole = (number: number, most: number) => Number.isInteger(number) && number >= 0 && number <= most;
const goodRun = (run: Run) => whole(run.score, 100_000_000) && whole(run.wave, 100_000) && whole(run.seconds, 1_000_000);
const goodName = (name: string) => name.length <= 12 && NAME.test(name);

async function everyone(ctx: GenericQueryCtx<Data>, group: string) {
	const rows = await ctx.db.query("players").withIndex("by_group", (q) => q.eq("group", group)).take(MOST_PLAYERS);
	rows.sort((a, b) => b.score - a.score || a.at - b.at);
	return rows.map(({ name, score, wave, seconds }) => ({ name, score, wave, seconds }));
}

const find = (ctx: GenericQueryCtx<Data>, group: string, name: string) =>
	ctx.db.query("players").withIndex("by_group_and_name", (q) => q.eq("group", group).eq("name", name)).unique();

async function keepBest(ctx: GenericMutationCtx<Data>, row: Data["players"]["document"], { score, wave, seconds }: Run) {
	if (score > row.score) {
		await ctx.db.patch(row._id, { score, wave, seconds, at: Date.now() });
	}
}

export const read = query({
	args: { group: v.string() },
	handler: async (ctx, { group }) => ({ players: GROUP.test(group) ? await everyone(ctx, group) : [] }),
});

// Puts a nickname on a board. If the name is there already, the answer is "taken", and the game asks "Is that you?"
// Saying yes sends itsMe. Anyone could say yes, which is fine among people who know each other, and it's how you
// keep your name on a new phone. was is your old nickname, when you're changing it. Only the device that made a name can
// move it, so saying yes to someone else's name can never take it off the board.
export const join = mutation({
	args: { group: v.string(), name: v.string(), device: v.string(), itsMe: v.boolean(), was: v.string(), ...run },
	handler: async (ctx, { group, name, device, itsMe, was, score, wave, seconds }) => {
		const best = { score, wave, seconds };
		if (!GROUP.test(group) || !goodName(name) || device.length !== 32 || !goodRun(best)) {
			return { status: "bad" as const, players: [] };
		}
		const there = await find(ctx, group, name);
		if (there && !there.devices.includes(device) && !itsMe) {
			return { status: "taken" as const, players: [] };
		}
		const before = was && was !== name ? await find(ctx, group, was) : null;
		const mine = before?.devices[0] === device ? before : null;
		if (there) {
			if (!there.devices.includes(device)) {
				const [maker, ...others] = there.devices;
				await ctx.db.patch(there._id, { devices: [maker, ...others.slice(-(MOST_DEVICES - 2)), device] });
			}
			await keepBest(ctx, there, mine && mine.score > score ? mine : best);
			if (mine) {
				await ctx.db.delete(mine._id);
			}
		} else if (mine) {
			await ctx.db.patch(mine._id, { name });
			await keepBest(ctx, mine, best);
		} else {
			const count = (await ctx.db.query("players").withIndex("by_group", (q) => q.eq("group", group)).take(MOST_PLAYERS)).length;
			if (count >= MOST_PLAYERS) {
				return { status: "full" as const, players: [] };
			}
			await ctx.db.insert("players", { group, name, ...best, at: Date.now(), devices: [device] });
		}
		return { status: "ok" as const, players: await everyone(ctx, group) };
	},
});

// Sends your best. Sending the same one twice changes nothing, so the game can safely try again after a bad signal.
// "missing" means the name isn't on the board any more, or isn't yours, and the game asks you to join again.
export const send = mutation({
	args: { group: v.string(), name: v.string(), device: v.string(), ...run },
	handler: async (ctx, { group, name, device, score, wave, seconds }) => {
		const best = { score, wave, seconds };
		if (!goodRun(best)) {
			return { status: "bad" as const, players: [] };
		}
		const row = await find(ctx, group, name);
		if (!row?.devices.includes(device)) {
			return { status: "missing" as const, players: [] };
		}
		await keepBest(ctx, row, best);
		return { status: "ok" as const, players: await everyone(ctx, group) };
	},
});
