import "dotenv/config";
import { z } from "zod";

const envSchema = z.object({
  PORT: z.coerce.number().int().min(1).max(65535).default(4000),
  MONGODB_URI: z.string().startsWith("mongodb"),
  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_REFRESH_SECRET: z.string().min(32),
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  CORS_ORIGIN: z.string().optional(),
  TRUSTED_PROXIES: z.string().optional(),
}).superRefine((env, context) => {
  if (env.JWT_ACCESS_SECRET === env.JWT_REFRESH_SECRET) {
    context.addIssue({ code: "custom", path: ["JWT_REFRESH_SECRET"], message: "Must differ from the access-token secret" });
  }
});

const result = envSchema.safeParse(process.env);
if (!result.success) {
  throw new Error(`Invalid environment configuration: ${z.prettifyError(result.error)}`);
}

export const config = {
  port: result.data.PORT,
  mongoUri: result.data.MONGODB_URI,
  accessSecret: result.data.JWT_ACCESS_SECRET,
  refreshSecret: result.data.JWT_REFRESH_SECRET,
  nodeEnv: result.data.NODE_ENV,
  corsOrigin: result.data.CORS_ORIGIN,
  trustedProxies: result.data.TRUSTED_PROXIES?.split(",").map(proxy => proxy.trim()).filter(Boolean) ?? [],
};
