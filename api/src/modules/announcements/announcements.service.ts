import { Announcement, Club, Membership } from "../../models";
import { fail } from "../../http";
import { pagination } from "../pagination";

export async function listAnnouncements(clubId: string, userId: string, isAdmin: boolean, page: number, limit: number) {
  const club = await Club.findById(clubId).select("isPrivate");
  if (!club) throw fail(404, "Club not found");
  if (club.isPrivate && !isAdmin) {
    const membership = await Membership.findOne({ clubId, userId, status: "approved" });
    if (!membership) throw fail(403, "Announcements are only available to club members");
  }
  const [data, total] = await Promise.all([
    Announcement.find({ clubId }).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(),
    Announcement.countDocuments({ clubId }),
  ]);
  return { data, pagination: pagination(page, limit, total) };
}

export async function createAnnouncement(clubId: string, authorId: string, title: string, body: string) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  return Announcement.create({ clubId, authorId, title, body });
}
