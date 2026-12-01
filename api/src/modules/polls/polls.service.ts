import { Poll, PollVote, Membership, Club } from "../../models";
import { fail } from "../../http";
import { pagination } from "../pagination";

export async function listPolls(clubId: string, userId: string, page: number, limit: number) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  if (!(await Membership.exists({ clubId, userId, status: "approved" }))) {
    throw fail(403, "Approved club membership required to view polls");
  }
  const [polls, total] = await Promise.all([
    Poll.find({ clubId }).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(),
    Poll.countDocuments({ clubId }),
  ]);
  const counts = await PollVote.aggregate([
    { $match: { pollId: { $in: polls.map(poll => poll._id) } } },
    { $group: { _id: { pollId: "$pollId", optionIndex: "$optionIndex" }, votes: { $sum: 1 } } },
  ]);
  const myVotes = await PollVote.find({
    pollId: { $in: polls.map(poll => poll._id) },
    userId,
  }).select("pollId optionIndex").lean();
  const data = polls.map(poll => ({
    ...poll,
    myVote: myVotes.find(vote => vote.pollId.equals(poll._id))?.optionIndex ?? null,
    options: poll.options.map((option, optionIndex) => ({
      ...option,
      votes: counts.find(item => item._id.pollId.equals(poll._id) && item._id.optionIndex === optionIndex)?.votes ?? 0,
    })),
  }));
  return { data, pagination: pagination(page, limit, total) };
}

export async function createPoll(clubId: string, authorId: string, question: string, options: string[], closesAt: Date) {
  if (!(await Club.exists({ _id: clubId }))) throw fail(404, "Club not found");
  return Poll.create({ clubId, authorId, question, options: options.map(text => ({ text })), closesAt });
}

export async function castVote(clubId: string, pollId: string, userId: string, optionIndex: number) {
  const membership = await Membership.findOne({ clubId, userId, status: "approved" });
  if (!membership) throw fail(403, "Only approved club members may vote");
  const poll = await Poll.findOne({ _id: pollId, clubId });
  if (!poll) throw fail(404, "Poll not found");
  if (poll.closesAt <= new Date()) throw fail(409, "Poll is closed");
  if (!poll.options[optionIndex]) throw fail(422, "Invalid poll option");
  try {
    await PollVote.create({ pollId, userId, optionIndex });
  } catch (error) {
    if (typeof error === "object" && error !== null && "code" in error && error.code === 11000) {
      throw fail(409, "You have already voted");
    }
    throw error;
  }
  const votes = await PollVote.countDocuments({ pollId, optionIndex });
  return { pollId, optionIndex, votes };
}

export async function deletePoll(clubId: string, pollId: string) {
  const poll = await Poll.findOneAndDelete({ _id: pollId, clubId });
  if (!poll) throw fail(404, "Poll not found");
  await PollVote.deleteMany({ pollId });
  return { clubId, pollId };
}
