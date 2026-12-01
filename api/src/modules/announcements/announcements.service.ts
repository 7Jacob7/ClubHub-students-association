import { Announcement, Club, Membership } from "../../models";
import { fail } from "../../http";
import { pagination } from "../pagination";

export async function listAnnouncements(clubId: string, userId: string, page: number, limit: number) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  if (!(await Membership.exists({ clubId, userId, status: "approved" }))) {
    throw fail(403, "Approved club membership required to view announcements");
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

export async function deleteAnnouncement(clubId: string, announcementId: string) {
  const announcement = await Announcement.findOneAndDelete({ _id: announcementId, clubId });
  if (!announcement) throw fail(404, "Announcement not found");
  return { clubId, announcementId };
}
