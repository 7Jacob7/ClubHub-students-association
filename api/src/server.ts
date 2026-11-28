import mongoose from "mongoose";
import app from "./app";
import { config } from "./config";

async function start() {
  await mongoose.connect(config.mongoUri);
  app.listen(config.port, () => console.log(`ClubHub API listening on http://localhost:${config.port}`));
}

start().catch(error => {
  console.error(error);
  process.exit(1);
});
