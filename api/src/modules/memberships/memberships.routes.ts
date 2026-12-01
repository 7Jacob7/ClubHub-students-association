import { Router } from "express";
import { z } from "zod";
import { authenticate, objectIdSchema, requireClubRole, validateParams } from "../../middleware/auth";
import * as controller from "./memberships.controller";

const router = Router({ mergeParams: true });
const clubPath = validateParams(z.object({ clubId: objectIdSchema }));

router.post("/", authenticate, clubPath, controller.request);
router.get("/me", authenticate, clubPath, controller.mine);
router.get("/", authenticate, clubPath, requireClubRole(["president", "treasurer"]), controller.list);
router.delete("/me", authenticate, clubPath, controller.leave);
router.patch("/:membershipId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, membershipId: objectIdSchema })),
  requireClubRole(["president"]), controller.update);
router.delete("/:membershipId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, membershipId: objectIdSchema })),
  requireClubRole(["president"], false), controller.remove);

export default router;
