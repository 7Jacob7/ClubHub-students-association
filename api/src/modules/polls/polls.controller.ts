import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import { paginationSchema } from "../pagination";
import * as service from "./polls.service";

export const list = asyncRoute(async (req, res) => {
  const query = paginationSchema.safeParse(req.query);
  if (!query.success) throw fail(400, "Invalid query parameters");
  const user = (req as AuthRequest).user!;
  res.json(await service.listPolls(req.params.clubId as string, user.id, query.data.page, query.data.limit));
});

export const create = asyncRoute(async (req, res) => {
  const parsed = z.object({
    question: z.string().trim().min(5).max(300),
    options: z.array(z.string().trim().min(1).max(120)).min(2).max(10),
    closesAt: z.iso.datetime(),
  }).safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  const closesAt = new Date(parsed.data.closesAt);
  if (closesAt <= new Date()) throw fail(422, "Closing date must be in the future");
  const user = (req as AuthRequest).user!;
  res.status(201).json({ data: await service.createPoll(req.params.clubId as string, user.id, parsed.data.question, parsed.data.options, closesAt) });
});

export const vote = asyncRoute(async (req, res) => {
  const parsed = z.object({ optionIndex: z.number().int().nonnegative() }).safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed");
  const user = (req as AuthRequest).user!;
  const result = await service.castVote(req.params.clubId as string, req.params.pollId as string, user.id, parsed.data.optionIndex);
  res.status(201).json({ data: result });
});

export const remove = asyncRoute(async (req, res) => {
  res.json({ data: await service.deletePoll(req.params.clubId as string, req.params.pollId as string) });
});
