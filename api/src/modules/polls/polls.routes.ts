import { Router } from "express";
import { z } from "zod";
import { authenticate, objectIdSchema, requireClubRole, validateParams } from "../../middleware/auth";
import * as controller from "./polls.controller";

const router = Router({ mergeParams: true });
router.get("/", authenticate, validateParams(z.object({ clubId: objectIdSchema })), controller.list);
router.post("/", authenticate, validateParams(z.object({ clubId: objectIdSchema })), requireClubRole(["president", "treasurer"]), controller.create);
router.post("/:pollId/votes", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, pollId: objectIdSchema })), controller.vote);
router.delete("/:pollId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, pollId: objectIdSchema })),
  requireClubRole(["president"], false), controller.remove);

export default router;
