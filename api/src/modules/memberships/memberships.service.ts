import { Club, Due, Membership, User } from "../../models";
import { fail } from "../../http";
import { pagination } from "../pagination";

export async function requestMembership(clubId: string, userId: string) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  const existing = await Membership.findOne({ clubId, userId });
  if (existing) throw fail(409, "Membership request already exists");
  return Membership.create({ clubId, userId, status: "pending", role: "member" });
}

export async function getMyMembership(clubId: string, userId: string) {
  return Membership.findOne({ clubId, userId }).lean();
}

export async function listMemberships(clubId: string, page: number, limit: number, status?: string) {
  const filter: Record<string, unknown> = { clubId, ...(status ? { status } : {}) };
  const [memberships, total] = await Promise.all([
    Membership.find(filter).populate({ path: "userId", model: User, select: "name email" })
      .sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(),
    Membership.countDocuments(filter),
  ]);
  return { data: memberships, pagination: pagination(page, limit, total) };
}

export async function updateMembership(clubId: string, membershipId: string, status: "approved" | "rejected", role?: "member" | "treasurer") {
  const membership = await Membership.findOne({ _id: membershipId, clubId });
  if (!membership) throw fail(404, "Membership not found");
  if (membership.role === "president") throw fail(409, "The club president role cannot be changed here");
  if (status === "approved" && membership.status === "pending" && role === "treasurer") {
    throw fail(409, "Approve the membership before assigning the treasurer role");
  }
  if (status === "approved" && role === "treasurer" && membership.role !== "treasurer") {
    const treasurerCount = await Membership.countDocuments({
      clubId,
      status: "approved",
      role: "treasurer",
    });
    if (treasurerCount >= 2) {
      throw fail(409, "A club can have at most two treasurers");
    }
  }
  membership.status = status;
  if (role && status === "approved") membership.role = role;
  if (status === "rejected") membership.role = "member";
  await membership.save();
  if (status === "approved") {
    await Due.updateMany(
      { clubId, "payments.userId": { $ne: membership.userId } },
      { $push: { payments: { userId: membership.userId, status: "pending" } } },
    );
  }
  await membership.populate({ path: "userId", model: User, select: "name email" });
  return membership;
}

export async function leaveClub(clubId: string, userId: string) {
  const membership = await Membership.findOne({ clubId, userId });
  if (!membership) throw fail(404, "Membership not found");
  if (membership.role === "president") throw fail(409, "The club president cannot leave the club");
  await Due.updateMany(
    { clubId },
    { $pull: { payments: { userId: membership.userId } } },
  );
  await membership.deleteOne();
  return { clubId };
}

export async function removeMember(clubId: string, membershipId: string) {
  const membership = await Membership.findOne({ _id: membershipId, clubId });
  if (!membership) throw fail(404, "Membership not found");
  if (membership.role === "president") throw fail(409, "The club president cannot be removed");
  await Due.updateMany(
    { clubId },
    { $pull: { payments: { userId: membership.userId } } },
  );
  await membership.deleteOne();
  return { clubId };
}
