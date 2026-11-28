import { Club, Membership } from "../../models";
import type { SortOrder } from "mongoose";
import { fail } from "../../http";
import { pagination } from "../pagination";

export async function listClubs(input: {
  page: number;
  limit: number;
  search?: string;
  category?: string;
  sort?: "name" | "newest";
}) {
  const filter: Record<string, unknown> = {};
  if (input.search) filter.$text = { $search: input.search };
  if (input.category) filter.category = input.category;
  const sort: Record<string, SortOrder> = input.sort === "newest" ? { createdAt: -1 } : { name: 1 };
  const [data, total] = await Promise.all([
    Club.find(filter).sort(sort).skip((input.page - 1) * input.limit).limit(input.limit).lean(),
    Club.countDocuments(filter),
  ]);
  return { data, pagination: pagination(input.page, input.limit, total) };
}

export async function getClub(clubId: string) {
  const club = await Club.findById(clubId).lean();
  if (!club) throw fail(404, "Club not found");
  return club;
}

export async function createClub(input: {
  name: string;
  description: string;
  category: string;
  isPrivate: boolean;
}, ownerId: string) {
  const club = await Club.create({ ...input, ownerId });
  await Membership.create({ clubId: club.id, userId: ownerId, role: "president", status: "approved" });
  return club;
}

export async function updateClub(clubId: string, input: {
  name?: string;
  description?: string;
  category?: string;
  isPrivate?: boolean;
}) {
  const club = await Club.findByIdAndUpdate(clubId, input, {
    returnDocument: "after",
    runValidators: true,
  });
  if (!club) throw fail(404, "Club not found");
  return club;
}
