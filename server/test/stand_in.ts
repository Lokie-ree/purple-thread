// A stand-in for Convex on this computer, for checks. It runs the real functions in convex/ against a pretend
// database, and answers over HTTP the way Convex does. It can't show that the real one is reachable.
// node test/stand_in.ts [port]
import { createServer } from "node:http";
import { convexTest } from "convex-test";
import { makeFunctionReference } from "convex/server";
import schema from "../convex/schema.ts";

export const newBoard = () =>
	convexTest(schema, {
		"../convex/board.ts": () => import("../convex/board.ts"),
		"../convex/_generated/server.js": async () => ({}),
	});

export function standIn() {
	const board = newBoard();
	const headers = { "access-control-allow-origin": "*", "access-control-allow-headers": "content-type", "content-type": "application/json" };
	return createServer(async (request, answer) => {
		let body = "";
		for await (const part of request) { body += part; }
		if (request.method === "OPTIONS") { answer.writeHead(204, headers).end(); return; }
		try {
			const { path, args } = JSON.parse(body);
			const value = request.url === "/api/query"
				? await board.query(makeFunctionReference<"query">(path), args)
				: await board.mutation(makeFunctionReference<"mutation">(path), args);
			answer.writeHead(200, headers).end(JSON.stringify({ status: "success", value, logLines: [] }));
		} catch (error) {
			answer.writeHead(200, headers).end(JSON.stringify({ status: "error", errorMessage: String(error), logLines: [] }));
		}
	});
}

if (process.argv[1] === import.meta.filename) {
	const port = Number(process.argv[2] ?? 8799);
	standIn().listen(port, () => console.log(`STAND-IN ready on ${port}`));
}
