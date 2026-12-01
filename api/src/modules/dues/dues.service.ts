import { Club, Due, Membership } from "../../models";
import { fail } from "../../http";
import { pagination } from "../pagination";

function memberId(value: unknown): string {
  if (typeof value === "object" && value !== null && "_id" in value) {
    const id = (value as { _id: { toString(): string } })._id;
    return id.toString();
  }
  return String(value);
}

export async function createDue(clubId: string, title: string, amountCents: number, dueDate: Date) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  const members = await Membership.find({ clubId, status: "approved" }).select("userId").lean();
  return Due.create({
    clubId,
    title,
    amountCents,
    dueDate,
    payments: members.map(member => ({ userId: member.userId, status: "pending" })),
  });
}

export async function listDues(
  clubId: string,
  userId: string,
  manager: boolean,
  page: number,
  limit: number,
  status?: "pending" | "paid" | "late",
) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  if (!(await Membership.exists({ clubId, userId, status: "approved" }))) {
    throw fail(403, "Approved club membership required to view dues");
  }
  const now = new Date();
  const filter: Record<string, unknown> = { clubId };
  if (status) {
    const paymentStatus = status === "paid" ? "paid" : "pending";
    const payment: Record<string, unknown> = { status: paymentStatus };
    if (!manager) payment.userId = userId;
    if (manager) payment.userId = { $exists: true };
    if (status === "late") filter.dueDate = { $lt: now };
    if (status === "pending") filter.dueDate = { $gte: now };
    filter.payments = { $elemMatch: payment };
  } else if (!manager) {
    filter["payments.userId"] = userId;
  }
  const [documents, total] = await Promise.all([
    Due.find(filter).populate("payments.userId", "name email")
      .sort({ dueDate: 1 }).skip((page - 1) * limit).limit(limit).lean(),
    Due.countDocuments(filter),
  ]);
  const data = documents.map(due => ({
    ...due,
    payments: manager
      ? due.payments.map(payment => ({
          ...payment,
          status: payment.status === "pending" && due.dueDate < now ? "late" : payment.status,
        }))
      : due.payments
          .filter(payment => memberId(payment.userId) === userId)
          .map(payment => ({
            ...payment,
            status: payment.status === "pending" && due.dueDate < now ? "late" : payment.status,
          })),
  }));
  return { data, pagination: pagination(page, limit, total) };
}

export async function updatePayment(clubId: string, dueId: string, userId: string, status: "pending" | "paid") {
  const due = await Due.findOneAndUpdate(
    { _id: dueId, clubId, "payments.userId": userId },
    { $set: { "payments.$.status": status, "payments.$.paidAt": status === "paid" ? new Date() : null } },
    { returnDocument: "after", runValidators: true },
  );
  if (!due) throw fail(404, "Due record or member payment not found");
  return due;
}

export async function deleteDue(clubId: string, dueId: string) {
  const due = await Due.findOneAndDelete({ _id: dueId, clubId });
  if (!due) throw fail(404, "Due not found");
  return { clubId, dueId };
}
