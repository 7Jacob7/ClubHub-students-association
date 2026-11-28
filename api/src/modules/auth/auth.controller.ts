import type { Request, Response } from "express";
import { z } from "zod";
import { asyncRoute, fail } from "../../http";
import { AuthRequest } from "../../middleware/auth";
import * as authService from "./auth.service";

const registerSchema = z.object({
  name: z.string().trim().min(2).max(100),
  email: z.email().transform(value => value.toLowerCase()),
  password: z.string().min(10).max(72),
});
const loginSchema = z.object({ email: z.email().transform(value => value.toLowerCase()), password: z.string().min(1) });
const refreshSchema = z.object({ refreshToken: z.string().min(20) });

export const register = asyncRoute(async (req, res) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  res.status(201).json({ data: await authService.register(parsed.data.name, parsed.data.email, parsed.data.password) });
});

export const login = asyncRoute(async (req, res) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  res.json({ data: await authService.login(parsed.data.email, parsed.data.password) });
});

export const refresh = asyncRoute(async (req, res) => {
  const parsed = refreshSchema.safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed", Object.fromEntries(parsed.error.issues.map(i => [i.path.join("."), i.message])));
  res.json({ data: await authService.rotateRefreshToken(parsed.data.refreshToken) });
});

export const logout = asyncRoute(async (req: Request, res: Response) => {
  const parsed = refreshSchema.optional().safeParse(req.body);
  if (!parsed.success) throw fail(422, "Validation failed");
  await authService.revokeRefreshToken((req as AuthRequest).user!.id, parsed.data?.refreshToken);
  res.status(204).send();
});
