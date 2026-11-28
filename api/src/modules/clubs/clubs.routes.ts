import { Router } from "express";
import { z } from "zod";
import { authenticate, objectIdSchema, validateParams } from "../../middleware/auth";
import { requireClubRole } from "../../middleware/auth";
import announcementsRouter from "../announcements/announcements.routes";
import duesRouter from "../dues/dues.routes";
import membershipsRouter from "../memberships/memberships.routes";
import pollsRouter from "../polls/polls.routes";
import * as controller from "./clubs.controller";

const router = Router();
router.get("/", controller.list);
router.post("/", authenticate, controller.create);
router.use("/:clubId/memberships", membershipsRouter);
router.use("/:clubId/announcements", announcementsRouter);
router.use("/:clubId/polls", pollsRouter);
router.use("/:clubId/dues", duesRouter);
router.get("/:clubId", authenticate, validateParams(z.object({ clubId: objectIdSchema })), controller.get);
router.patch("/:clubId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema })),
  requireClubRole(["president"]), controller.update);

export default router;
