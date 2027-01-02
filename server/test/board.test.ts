import assert from "node:assert/strict";
import { test } from "node:test";
import { makeFunctionReference } from "convex/server";
import { newBoard } from "./stand_in.ts";

const PHONE = "a".repeat(32);
const LAPTOP = "b".repeat(32);

function setUp() {
	const board = newBoard();
	const run = (score: number) => ({ score, wave: 3, seconds: 20 });
	return {
		join: (group: string, name: string, device: string, score = 0, more: object = {}) =>
			board.mutation(makeFunctionReference<"mutation">("board:join"), { group, name, device, itsMe: false, was: "", ...run(score), ...more }),
		send: (group: string, name: string, device: string, score: number) =>
			board.mutation(makeFunctionReference<"mutation">("board:send"), { group, name, device, ...run(score) }),
		names: async (group: string) =>
			(await board.query(makeFunctionReference<"query">("board:read"), { group })).players.map((row: { name: string; score: number }) => `${row.name} ${row.score}`),
	};
}

test("the best score is on top, and a lower one never replaces it", async () => {
	const { join, send, names } = setUp();
	await join("PORCH", "FERN", PHONE, 100);
	await join("PORCH", "MOSS", LAPTOP, 300);
	assert.deepEqual(await names("PORCH"), ["MOSS 300", "FERN 100"]);
	await send("PORCH", "FERN", PHONE, 500);
	await send("PORCH", "FERN", PHONE, 50);
	assert.deepEqual(await names("PORCH"), ["FERN 500", "MOSS 300"]);
});

test("in a tie, whoever got there first stays on top", async () => {
	const { join, names } = setUp();
	await join("PORCH", "FERN", PHONE, 100);
	await new Promise((done) => setTimeout(done, 5));
	await join("PORCH", "MOSS", LAPTOP, 100);
	assert.deepEqual(await names("PORCH"), ["FERN 100", "MOSS 100"]);
});

test("two groups never see each other", async () => {
	const { join, names } = setUp();
	await join("PORCH", "FERN", PHONE, 100);
	await join("ATTIC", "FERN", LAPTOP, 900);
	assert.deepEqual(await names("PORCH"), ["FERN 100"]);
	assert.deepEqual(await names("ATTIC"), ["FERN 900"]);
	assert.deepEqual(await names("PORC"), []);
});

test("a name that's taken asks, and 'that's me' keeps the better score", async () => {
	const { join, send, names } = setUp();
	await join("PORCH", "FERN", PHONE, 700);
	assert.equal((await join("PORCH", "FERN", LAPTOP, 100)).status, "taken");
	assert.equal((await send("PORCH", "FERN", LAPTOP, 9000)).status, "missing");
	const answer = await join("PORCH", "FERN", LAPTOP, 100, { itsMe: true });
	assert.equal(answer.players[0].score, 700);
	assert.equal((await send("PORCH", "FERN", PHONE, 800)).status, "ok");
	assert.equal((await send("PORCH", "FERN", LAPTOP, 900)).status, "ok");
	assert.deepEqual(await names("PORCH"), ["FERN 900"]);
});

test("changing your name moves your score, but nobody can move yours", async () => {
	const { join, names } = setUp();
	await join("PORCH", "FRNE", PHONE, 700);
	await join("PORCH", "FERN", PHONE, 0, { was: "FRNE" });
	assert.deepEqual(await names("PORCH"), ["FERN 700"]);
	await join("PORCH", "MOSS", LAPTOP, 5, { was: "FERN" });
	assert.deepEqual(await names("PORCH"), ["FERN 700", "MOSS 5"]);
});

test("saying 'that's me' to someone else's name can't take it off the board", async () => {
	const { join, names } = setUp();
	await join("PORCH", "FERN", PHONE, 700);
	await join("PORCH", "FERN", LAPTOP, 5, { itsMe: true });
	await join("PORCH", "MOSS", LAPTOP, 5, { was: "FERN" });
	assert.deepEqual(await names("PORCH"), ["FERN 700", "MOSS 5"]);
});

test("moving onto a name that's already yours keeps the better of the two", async () => {
	const { join, names } = setUp();
	await join("PORCH", "FERN", PHONE, 700);
	await join("PORCH", "MOSS", LAPTOP, 5);
	await join("PORCH", "MOSS", PHONE, 0, { was: "FERN", itsMe: true });
	assert.deepEqual(await names("PORCH"), ["MOSS 700"]);
});

test("bad names, codes and scores are turned away", async () => {
	const { join, names } = setUp();
	const bad = [
		await join("PO", "FERN", PHONE), await join("PORCH", "", PHONE), await join("PORCH", "A NAME TOO LONG", PHONE),
		await join("PORCH", "<B>", PHONE), await join("PORCH", "FERN ", PHONE), await join("PORCH", "FERN", "short"),
		await join("PORCH", "FERN", PHONE, -1), await join("PORCH", "FERN", PHONE, 1.5), await join("PORCH", "FERN", PHONE, 1e12),
	];
	assert.ok(bad.every((answer) => answer.status === "bad"));
	assert.deepEqual(await names("PORCH"), []);
});

test("a board holds 100, and never gives away a device's token", async () => {
	const { join } = setUp();
	for (let i = 0; i < 100; i++) { await join("PORCH", `P${i}`, PHONE, i); }
	assert.equal((await join("PORCH", "FERN", PHONE)).status, "full");
	const answer = await join("PORCH", "P5", PHONE, 5000);
	assert.equal(answer.players.length, 100);
	assert.equal(answer.players[0].name, "P5");
	assert.ok(!JSON.stringify(answer).includes(PHONE));
});
