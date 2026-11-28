import { afterAll, beforeAll, describe, expect, it } from "vitest";
import request from "supertest";
import mongoose from "mongoose";
import { MongoMemoryServer } from "mongodb-memory-server";

describe("ClubHub REST API", () => {
  let mongo: MongoMemoryServer;
  let app: typeof import("../src/app").default;

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    process.env.MONGODB_URI = mongo.getUri("clubhub-test");
    process.env.JWT_ACCESS_SECRET = "test-access-secret-that-is-long-enough-123";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret-that-is-long-enough-456";
    process.env.NODE_ENV = "test";
    ({ default: app } = await import("../src/app"));
    await mongoose.connect(process.env.MONGODB_URI);
  }, 120_000);

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  it("supports the T19 workflows and isolates each club's permissions", async () => {
    const createUser = async (name: string, email: string) => {
      const registration = await request(app)
        .post("/api/v1/auth/register")
        .send({ name, email, password: "StrongPassword123", globalRole: "admin" })
        .expect(201);
      const login = await request(app)
        .post("/api/v1/auth/login")
        .send({ email, password: "StrongPassword123" })
        .expect(200);
      return {
        id: registration.body.data.id as string,
        token: login.body.data.accessToken as string,
        refreshToken: login.body.data.refreshToken as string,
      };
    };

    const presidentA = await createUser("President A", "president-a@example.test");
    const presidentB = await createUser("President B", "president-b@example.test");
    const member = await createUser("Member", "member@example.test");
    const visitor = await createUser("Visitor", "visitor@example.test");

    const clubAResponse = await request(app)
      .post("/api/v1/clubs")
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({
        name: "Robotics Club",
        description: "A club for campus robotics projects.",
        category: "Technology",
        isPrivate: true,
        ownerId: visitor.id,
      })
      .expect(201);
    const clubA = clubAResponse.body.data._id as string;
    const clubBResponse = await request(app)
      .post("/api/v1/clubs")
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({
        name: "Music Club",
        description: "A campus music association for students.",
        category: "Arts",
      })
      .expect(201);
    const clubB = clubBResponse.body.data._id as string;

    const directory = await request(app)
      .get("/api/v1/clubs?search=robotics&category=Technology&sort=name&page=1&limit=10")
      .expect(200);
    expect(directory.body.data).toHaveLength(1);
    expect(directory.body.data[0]._id).toBe(clubA);

    const joinRequest = await request(app)
      .post(`/api/v1/clubs/${clubA}/memberships`)
      .set("Authorization", `Bearer ${member.token}`)
      .expect(201);
    const membershipId = joinRequest.body.data._id as string;
    await request(app)
      .patch(`/api/v1/clubs/${clubA}/memberships/${membershipId}`)
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({ status: "approved", role: "member", ignored: "dropped" })
      .expect(200);

    const announcement = await request(app)
      .post(`/api/v1/clubs/${clubA}/announcements`)
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({ title: "Meeting", body: "The club meets on Friday." })
      .expect(201);
    expect(announcement.body.data.title).toBe("Meeting");
    await request(app)
      .get(`/api/v1/clubs/${clubA}/announcements`)
      .set("Authorization", `Bearer ${member.token}`)
      .expect(200);
    await request(app)
      .get(`/api/v1/clubs/${clubA}/announcements`)
      .set("Authorization", `Bearer ${visitor.token}`)
      .expect(403);

    const poll = await request(app)
      .post(`/api/v1/clubs/${clubA}/polls`)
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({
        question: "Which project should we build?",
        options: ["Robot", "Drone"],
        closesAt: new Date(Date.now() + 60_000).toISOString(),
      })
      .expect(201);
    const pollId = poll.body.data._id as string;
    await request(app)
      .post(`/api/v1/clubs/${clubA}/polls/${pollId}/votes`)
      .set("Authorization", `Bearer ${member.token}`)
      .send({ optionIndex: 0 })
      .expect(201);
    await request(app)
      .post(`/api/v1/clubs/${clubA}/polls/${pollId}/votes`)
      .set("Authorization", `Bearer ${member.token}`)
      .send({ optionIndex: 1 })
      .expect(409);
    await request(app)
      .post(`/api/v1/clubs/${clubA}/polls/${pollId}/votes`)
      .set("Authorization", `Bearer ${visitor.token}`)
      .send({ optionIndex: 0 })
      .expect(403);

    const due = await request(app)
      .post(`/api/v1/clubs/${clubA}/dues`)
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({
        title: "Annual membership",
        amountCents: 2500,
        dueDate: new Date(Date.now() + 86_400_000).toISOString(),
      })
      .expect(201);
    const dueId = due.body.data._id as string;
    const memberDues = await request(app)
      .get(`/api/v1/clubs/${clubA}/dues`)
      .set("Authorization", `Bearer ${member.token}`)
      .expect(200);
    expect(memberDues.body.data).toHaveLength(1);
    expect(memberDues.body.data[0].payments).toHaveLength(1);
    expect(memberDues.body.data[0].payments[0].userId._id).toBe(member.id);
    await request(app)
      .patch(`/api/v1/clubs/${clubA}/dues/${dueId}/payments/${member.id}`)
      .set("Authorization", `Bearer ${presidentA.token}`)
      .send({ status: "paid" })
      .expect(200);

    await request(app)
      .patch(`/api/v1/clubs/${clubA}`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({ name: "Hijacked club" })
      .expect(403);
    await request(app)
      .get(`/api/v1/clubs/${clubA}/memberships`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .expect(403);
    await request(app)
      .post(`/api/v1/clubs/${clubA}/announcements`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({ title: "Unauthorized", body: "This must not be allowed." })
      .expect(403);
    await request(app)
      .post(`/api/v1/clubs/${clubA}/polls`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({
        question: "Unauthorized poll?",
        options: ["Yes", "No"],
        closesAt: new Date(Date.now() + 60_000).toISOString(),
      })
      .expect(403);
    await request(app)
      .post(`/api/v1/clubs/${clubA}/dues`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({
        title: "Unauthorized due",
        amountCents: 100,
        dueDate: new Date(Date.now() + 86_400_000).toISOString(),
      })
      .expect(403);
    await request(app)
      .patch(`/api/v1/clubs/${clubA}/dues/${dueId}/payments/${member.id}`)
      .set("Authorization", `Bearer ${presidentB.token}`)
      .send({ status: "pending" })
      .expect(403);

    const oldRefresh = presidentA.refreshToken;
    const rotated = await request(app)
      .post("/api/v1/auth/refresh")
      .send({ refreshToken: oldRefresh })
      .expect(200);
    expect(rotated.body.data.refreshToken).not.toBe(oldRefresh);
    await request(app)
      .post("/api/v1/auth/refresh")
      .send({ refreshToken: oldRefresh })
      .expect(401);
  }, 120_000);
});
