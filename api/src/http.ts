import type { Request, Response, NextFunction } from "express";

export interface ApiError extends Error {
  status: number;
  fields?: Record<string, string>;
}

export function fail(status: number, message: string, fields?: Record<string, string>): ApiError {
  const error = new Error(message) as ApiError;
  error.status = status;
  error.fields = fields;
  return error;
}

export function asyncRoute(handler: (req: Request, res: Response, next: NextFunction) => Promise<unknown>) {
  return (req: Request, res: Response, next: NextFunction) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}
