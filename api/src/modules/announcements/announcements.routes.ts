import { Router } from "express";
import { z } from "zod";
import { authenticate, objectIdSchema, requireClubRole, validateParams } from "../../middleware/auth";
import * as controller from "./announcements.controller";

const router = Router({ mergeParams: true });
const clubPath = validateParams(z.object({ clubId: objectIdSchema }));

router.get("/", authenticate, clubPath, controller.list);
router.post("/", authenticate, clubPath, requireClubRole(["president", "treasurer"]), controller.create);
router.delete("/:announcementId", authenticate,
  validateParams(z.object({ clubId: objectIdSchema, announcementId: objectIdSchema })),
  requireClubRole(["president"], false), controller.remove);

export default router;
