import express from "express";
import helmet from "helmet";
import cors from "cors";
import { config } from "./config";
import { fail, type ApiError } from "./http";
import authRouter from "./modules/auth/auth.routes";
import clubsRouter from "./modules/clubs/clubs.routes";

const app = express();
if (config.trustedProxies.length > 0) app.set("trust proxy", config.trustedProxies);
app.use(helmet());
app.use(cors({
  origin: (origin, callback) => {
    const allowedOrigins = new Set([
      "https://clubhub-mocha-chi.vercel.app",
      "https://web-rose-six-qseen3wojz.vercel.app",
      "https://clubhubt19.vercel.app",
      ...(config.corsOrigin
        ? config.corsOrigin.split(",").map(value => value.trim())
        : []),
    ]);
    if (!origin || allowedOrigins.has(origin)) {
      callback(null, true);
      return;
    }
    callback(null, false);
  },
}));
app.use(express.json({ limit: "64kb" }));

app.get("/api/v1/health", (_req, res) => res.json({ status: "ok" }));
app.use("/api/v1/auth", authRouter);
app.use("/api/v1/clubs", clubsRouter);

app.use((req, _res, next) => next(fail(404, `Route ${req.method} ${req.path} not found`)));

app.use((error: ApiError, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  let status = error.status && error.status >= 400 && error.status < 600 ? error.status : 500;
  let message = status === 500 ? "Internal server error" : error.message;
  const fields = error.fields;

  if ("type" in error && error.type === "entity.parse.failed") {
    status = 400;
    message = "Malformed JSON request body";
  } else if ("name" in error && error.name === "CastError") {
    status = 400;
    message = "Invalid resource identifier";
  } else if ("name" in error && error.name === "ValidationError") {
    status = 422;
    message = "Validation failed";
  } else if ("code" in error && error.code === 11000) {
    status = 409;
    message = "A resource with these unique fields already exists";
  }

  if (status === 500) console.error(error);
  res.status(status).json({ error: { status, message, ...(fields ? { fields } : {}) } });
});

export default app;
