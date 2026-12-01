import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import { Membership } from "../../models";
import { paginationSchema } from "../pagination";
import * as service from "./dues.service";

export const list = asyncRoute(async (req, res) => {
  const schema = paginationSchema.extend({ status: z.enum(["pending", "paid", "late"]).optional() });
  const parsed = schema.safeParse(req.query);
  if (!parsed.success) throw fail(400, "Invalid query parameters");
  const user = (req as AuthRequest).user!;
  const manager = user.globalRole === "admin" || Boolean(await Membership.exists({
    clubId: req.params.clubId,
    userId: user.id,
    status: "approved",
    role: { $in: ["president", "treasurer"] },
  }));
  res.json(await service.listDues(req.params.clubId as string, user.id, manager, parsed.data.page, parsed.data.limit, parsed.data.status));
});

export const create = asyncRoute(async (req, res) => {
  const parsed = z.object({
    title: z.string().trim().min(2).max(160),
    amountCents: z.number().int().positive().max(Number.MAX_SAFE_INTEGER),
    dueDate: z.iso.datetime(),
  }).safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  res.status(201).json({
    data: await service.createDue(req.params.clubId as string, parsed.data.title, parsed.data.amountCents, new Date(parsed.data.dueDate)),
  });
});

export const updatePayment = asyncRoute(async (req, res) => {
  const parsed = z.object({ status: z.enum(["pending", "paid"]) }).safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed");
  res.json({
    data: await service.updatePayment(
      req.params.clubId as string,
      req.params.dueId as string,
      req.params.userId as string,
      parsed.data.status,
    ),
  });
});

export const remove = asyncRoute(async (req, res) => {
  res.json({ data: await service.deleteDue(req.params.clubId as string, req.params.dueId as string) });
});
