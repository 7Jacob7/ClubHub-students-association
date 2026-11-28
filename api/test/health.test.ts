import { describe, expect, it } from "vitest";
import request from "supertest";

describe("API health", () => {
  it("returns the service status", async () => {
    process.env.MONGODB_URI = "mongodb://127.0.0.1:27017/clubhub-test";
    process.env.JWT_ACCESS_SECRET = "test-access-secret-that-is-long-enough-123";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret-that-is-long-enough-456";
    process.env.TRUSTED_PROXIES = "";
    const { default: app } = await import("../src/app");

    const response = await request(app).get("/api/v1/health");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: "ok" });
  }, 15000);

  it("does not let spoofed forwarded IPs bypass authentication rate limits", async () => {
    const { default: app } = await import("../src/app");
    const statuses: number[] = [];
    for (let attempt = 1; attempt <= 31; attempt++) {
      const response = await request(app)
        .post("/api/v1/auth/register")
        .set("X-Forwarded-For", `198.51.100.${attempt}`)
        .send({});
      statuses.push(response.status);
    }

    expect(statuses.slice(0, 30).every(status => status === 422)).toBe(true);
    expect(statuses[30]).toBe(429);
  }, 15000);
});
