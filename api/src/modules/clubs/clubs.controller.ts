import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import * as service from "./clubs.service";
import { paginationSchema } from "../pagination";

const directoryQuery = paginationSchema.extend({
  search: z.string().trim().min(1).max(100).optional(),
  category: z.string().trim().min(1).max(50).optional(),
  sort: z.enum(["name", "newest"]).default("name"),
});

export const list = asyncRoute(async (req, res) => {
  const query = directoryQuery.safeParse(req.query);
  if (!query.success) throw fail(400, "Invalid query parameters", Object.fromEntries(query.error.issues.map(i => [i.path.join("."), i.message])));
  res.json(await service.listClubs(query.data));
});

export const get = asyncRoute(async (req, res) => {
  res.json({ data: await service.getClub(req.params.clubId as string) });
});

export const create = asyncRoute(async (req, res) => {
  const schema = z.object({
    name: z.string().trim().min(2).max(120),
    description: z.string().trim().min(10).max(2000),
    category: z.string().trim().min(2).max(50),
    isPrivate: z.boolean().default(true),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  const user = (req as AuthRequest).user!;
  res.status(201).json({ data: await service.createClub(parsed.data, user.id) });
});

export const update = asyncRoute(async (req, res) => {
  const schema = z.object({
    name: z.string().trim().min(2).max(120).optional(),
    description: z.string().trim().min(10).max(2000).optional(),
    category: z.string().trim().min(2).max(50).optional(),
    isPrivate: z.boolean().optional(),
  }).refine(value => Object.keys(value).length > 0, "Provide at least one field");
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  res.json({ data: await service.updateClub(req.params.clubId as string, parsed.data) });
});
