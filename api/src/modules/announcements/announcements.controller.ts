import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import { paginationSchema } from "../pagination";
import * as service from "./announcements.service";

export const list = asyncRoute(async (req, res) => {
  const query = paginationSchema.safeParse(req.query);
  if (!query.success) throw fail(400, "Invalid query parameters");
  const user = (req as AuthRequest).user!;
  res.json(await service.listAnnouncements(req.params.clubId as string, user.id, query.data.page, query.data.limit));
});

export const create = asyncRoute(async (req, res) => {
  const parsed = z.object({
    title: z.string().trim().min(2).max(160),
    body: z.string().trim().min(2).max(5000),
  }).safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  const user = (req as AuthRequest).user!;
  const announcement = await service.createAnnouncement(req.params.clubId as string, user.id, parsed.data.title, parsed.data.body);
  res.status(201).json({ data: announcement });
});

export const remove = asyncRoute(async (req, res) => {
  res.json({ data: await service.deleteAnnouncement(req.params.clubId as string, req.params.announcementId as string) });
});
