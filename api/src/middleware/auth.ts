import jwt from "jsonwebtoken";
import type { NextFunction, Request, Response } from "express";
import { z } from "zod";
import { config } from "../config";
import { Membership, type ClubRole } from "../models";
import { fail } from "../http";

export interface AuthRequest extends Request {
  user?: { id: string; globalRole: "student" | "admin" };
}

export const objectIdSchema = z.string().regex(/^[a-f\d]{24}$/i, "Invalid resource identifier");

export function validateParams(schema: z.ZodType) {
  return (req: Request, _res: Response, next: NextFunction) => {
    const result = schema.safeParse(req.params);
    if (!result.success) return next(fail(400, "Invalid path parameters", Object.fromEntries(result.error.issues.map(issue => [issue.path.join("."), issue.message]))));
    next();
  };
}

export function validateQuery(schema: z.ZodType) {
  return (req: Request, _res: Response, next: NextFunction) => {
    const result = schema.safeParse(req.query);
    if (!result.success) return next(fail(400, "Invalid query parameters", Object.fromEntries(result.error.issues.map(issue => [issue.path.join("."), issue.message]))));
    next();
  };
}

export function authenticate(req: AuthRequest, _res: Response, next: NextFunction) {
  const header = req.headers.authorization;
  if (!header?.startsWith("Bearer ")) return next(fail(401, "Authentication required"));
  try {
    const payload = jwt.verify(header.slice(7), config.accessSecret) as jwt.JwtPayload;
    if (!payload.sub || (payload.globalRole !== "admin" && payload.globalRole !== "student")) {
      return next(fail(401, "Invalid access token"));
    }
    req.user = { id: payload.sub, globalRole: payload.globalRole };
    next();
  } catch {
    next(fail(401, "Invalid or expired access token"));
  }
}

export function requireClubRole(roles: ClubRole[], allowGlobalAdmin = true) {
  return async (req: AuthRequest, _res: Response, next: NextFunction) => {
    if (!req.user) return next(fail(401, "Authentication required"));
    if (allowGlobalAdmin && req.user.globalRole === "admin") return next();
    const clubId = req.params.clubId;
    if (typeof clubId !== "string") return next(fail(400, "Invalid club identifier"));
    const membership = await Membership.findOne({ clubId, userId: req.user.id, status: "approved" });
    if (!membership || !roles.includes(membership.role as ClubRole)) return next(fail(403, "Insufficient club permission"));
    next();
  };
}
