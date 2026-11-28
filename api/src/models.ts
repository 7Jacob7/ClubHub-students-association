import { Schema, model, Types } from "mongoose";

export type ClubRole = "member" | "treasurer" | "president";

const userSchema = new Schema({
  name: { type: String, required: true, trim: true, maxlength: 100 },
  email: { type: String, required: true, unique: true, lowercase: true, trim: true },
  passwordHash: { type: String, required: true, select: false },
  globalRole: { type: String, enum: ["student", "admin"], default: "student" },
  refreshTokens: { type: [String], default: [], select: false },
}, { timestamps: true });
userSchema.index({ refreshTokens: 1 });

export const User = model("User", userSchema);

const clubSchema = new Schema({
  name: { type: String, required: true, trim: true, unique: true, maxlength: 120 },
  description: { type: String, required: true, maxlength: 2000 },
  category: { type: String, required: true, trim: true, index: true },
  isPrivate: { type: Boolean, default: true },
  ownerId: { type: Types.ObjectId, ref: "User", required: true, index: true },
}, { timestamps: true });
clubSchema.index({ name: "text", description: "text" });
clubSchema.index({ createdAt: -1 });

export const Club = model("Club", clubSchema);

const membershipSchema = new Schema({
  clubId: { type: Types.ObjectId, ref: "Club", required: true, index: true },
  userId: { type: Types.ObjectId, ref: "User", required: true, index: true },
  role: { type: String, enum: ["member", "treasurer", "president"], default: "member" },
  status: { type: String, enum: ["pending", "approved", "rejected"], default: "pending" },
}, { timestamps: true });
membershipSchema.index({ clubId: 1, userId: 1 }, { unique: true });
membershipSchema.index({ clubId: 1, status: 1, createdAt: -1 });

export const Membership = model("Membership", membershipSchema);

const announcementSchema = new Schema({
  clubId: { type: Types.ObjectId, ref: "Club", required: true, index: true },
  authorId: { type: Types.ObjectId, ref: "User", required: true },
  title: { type: String, required: true, trim: true, maxlength: 160 },
  body: { type: String, required: true, maxlength: 5000 },
}, { timestamps: true });
announcementSchema.index({ clubId: 1, createdAt: -1 });

export const Announcement = model("Announcement", announcementSchema);

const dueSchema = new Schema({
  clubId: { type: Types.ObjectId, ref: "Club", required: true, index: true },
  title: { type: String, required: true, maxlength: 160 },
  amountCents: { type: Number, required: true, min: 1 },
  dueDate: { type: Date, required: true },
  payments: [{
    userId: { type: Types.ObjectId, ref: "User", required: true },
    status: { type: String, enum: ["pending", "paid", "late"], default: "pending" },
    paidAt: Date,
  }],
}, { timestamps: true });
dueSchema.index({ clubId: 1, dueDate: 1 });
dueSchema.index({ clubId: 1, "payments.userId": 1 });

export const Due = model("Due", dueSchema);

const pollSchema = new Schema({
  clubId: { type: Types.ObjectId, ref: "Club", required: true, index: true },
  authorId: { type: Types.ObjectId, ref: "User", required: true },
  question: { type: String, required: true, maxlength: 300 },
  options: [{ text: { type: String, required: true, maxlength: 120 } }],
  closesAt: { type: Date, required: true },
}, { timestamps: true });
pollSchema.index({ clubId: 1, createdAt: -1 });

export const Poll = model("Poll", pollSchema);

const pollVoteSchema = new Schema({
  pollId: { type: Types.ObjectId, ref: "Poll", required: true },
  userId: { type: Types.ObjectId, ref: "User", required: true },
  optionIndex: { type: Number, required: true, min: 0 },
}, { timestamps: true });
pollVoteSchema.index({ pollId: 1, userId: 1 }, { unique: true });
pollVoteSchema.index({ pollId: 1, optionIndex: 1 });

export const PollVote = model("PollVote", pollVoteSchema);
