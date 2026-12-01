import { Router } from "express";
import { z } from "zod";
import { authenticate, objectIdSchema, requireClubRole, validateParams } from "../../middleware/auth";
import * as controller from "./dues.controller";

const router = Router({ mergeParams: true });
const clubPath = validateParams(z.object({ clubId: objectIdSchema }));

router.get("/", authenticate, clubPath, controller.list);
router.post("/", authenticate, clubPath, requireClubRole(["president", "treasurer"]), controller.create);
router.patch("/:dueId/payments/:userId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, dueId: objectIdSchema, userId: objectIdSchema })),
  requireClubRole(["president", "treasurer"]), controller.updatePayment);
router.delete("/:dueId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, dueId: objectIdSchema })),
  requireClubRole(["president"], false), controller.remove);

export default router;
