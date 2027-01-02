import { defineSchema, defineTable } from "convex/server";
import { v } from "convex/values";

// One table, one row per nickname in a group. There are no accounts, emails or real names.
export default defineSchema({
	players: defineTable({
		group: v.string(),
		name: v.string(),
		score: v.number(),
		// The furthest wave of that run. The game turns it into a lap and a level.
		wave: v.number(),
		seconds: v.number(),
		// When the score was set, so the first to reach a score stays on top in a tie.
		at: v.number(),
		// Random tokens, one for each device that plays under this name. The first one made it. They never leave the server.
		devices: v.array(v.string()),
	})
		.index("by_group", ["group"])
		.index("by_group_and_name", ["group", "name"]),
});
