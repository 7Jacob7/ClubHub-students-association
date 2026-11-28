import bcrypt from "bcryptjs";
import crypto from "node:crypto";
import jwt from "jsonwebtoken";
import { User } from "../../models";
import { config } from "../../config";
import { fail } from "../../http";

function hashRefreshToken(token: string): string {
  return crypto.createHmac("sha256", config.refreshSecret).update(token).digest("hex");
}

export async function register(name: string, email: string, password: string) {
  try {
    const user = await User.create({ name, email, passwordHash: await bcrypt.hash(password, 12) });
    return { id: user.id, name: user.name, email: user.email };
  } catch (error) {
    if (typeof error === "object" && error !== null && "code" in error && error.code === 11000) {
      throw fail(409, "Email already registered");
    }
    throw error;
  }
}

export async function login(email: string, password: string) {
  const user = await User.findOne({ email }).select("+passwordHash");
  if (!user || !(await bcrypt.compare(password, user.passwordHash))) throw fail(401, "Invalid credentials");
  const refreshToken = crypto.randomBytes(48).toString("hex");
  await User.updateOne({ _id: user._id }, { $push: { refreshTokens: hashRefreshToken(refreshToken) } });
  return {
    accessToken: jwt.sign({ sub: user.id, globalRole: user.globalRole }, config.accessSecret, { expiresIn: "15m" }),
    refreshToken,
    user: { id: user.id, name: user.name, email: user.email },
  };
}

export async function rotateRefreshToken(token: string) {
  const oldHash = hashRefreshToken(token);
  const user = await User.findOne({ refreshTokens: oldHash });
  if (!user) throw fail(401, "Invalid refresh token");
  const nextToken = crypto.randomBytes(48).toString("hex");
  const nextHash = hashRefreshToken(nextToken);
  const rotation = await User.updateOne(
    { _id: user._id, refreshTokens: oldHash },
    [{
      $set: {
        refreshTokens: {
          $concatArrays: [
            { $filter: { input: "$refreshTokens", as: "token", cond: { $ne: ["$$token", oldHash] } } },
            [nextHash],
          ],
        },
      },
    }],
    { updatePipeline: true },
  );
  if (rotation.modifiedCount !== 1) throw fail(401, "Refresh token has already been used");
  return {
    accessToken: jwt.sign({ sub: user.id, globalRole: user.globalRole }, config.accessSecret, { expiresIn: "15m" }),
    refreshToken: nextToken,
  };
}

export async function revokeRefreshToken(userId: string, token?: string) {
  if (!token) return;
  await User.updateOne({ _id: userId }, { $pull: { refreshTokens: hashRefreshToken(token) } });
}
