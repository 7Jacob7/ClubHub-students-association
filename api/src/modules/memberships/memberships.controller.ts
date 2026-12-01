import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import { paginationSchema } from "../pagination";
import * as service from "./memberships.service";

export const request = asyncRoute(async (req, res) => {
  const user = (req as AuthRequest).user!;
  const membership = await service.requestMembership(req.params.clubId as string, user.id);
  res.status(201).json({ data: membership });
});

export const mine = asyncRoute(async (req, res) => {
  const user = (req as AuthRequest).user!;
  res.json({ data: await service.getMyMembership(req.params.clubId as string, user.id) });
});

export const list = asyncRoute(async (req, res) => {
  const schema = paginationSchema.extend({ status: z.enum(["pending", "approved", "rejected"]).optional() });
  const parsed = schema.safeParse(req.query);
  if (!parsed.success) throw fail(400, "Invalid query parameters");
  res.json(await service.listMemberships(req.params.clubId as string, parsed.data.page, parsed.data.limit, parsed.data.status));
});

export const update = asyncRoute(async (req, res) => {
  const schema = z.object({ status: z.enum(["approved", "rejected"]), role: z.enum(["member", "treasurer"]).optional() });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  const membership = await service.updateMembership(req.params.clubId as string, req.params.membershipId as string, parsed.data.status, parsed.data.role);
  res.json({ data: membership });
});

export const leave = asyncRoute(async (req, res) => {
  const user = (req as AuthRequest).user!;
  res.json({ data: await service.leaveClub(req.params.clubId as string, user.id) });
});

export const remove = asyncRoute(async (req, res) => {
  res.json({ data: await service.removeMember(req.params.clubId as string, req.params.membershipId as string) });
});
