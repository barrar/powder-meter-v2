import type { NextFunction, Request, Response } from "express";
import { ZodError, type ZodSchema } from "zod";
import type { ApiError } from "../types/contracts";
import { adminAppCheck, adminAuth } from "./firebase";
import { ApiHttpError, asApiHttpError } from "./httpErrors";

declare module "express-serve-static-core" {
  interface Request {
    uid?: string;
  }
}

const extractBearerToken = (value?: string) => {
  if (!value) return null;
  const [scheme, token] = value.split(" ");
  if (scheme !== "Bearer" || !token) return null;
  return token;
};

const extractAppCheckToken = (value?: string) => {
  if (!value) return null;
  return value.trim() || null;
};

const APP_CHECK_REQUIRED_BY_DEFAULT = true;

const isAppCheckRequired = () => {
  if (!process.env.REQUIRE_APP_CHECK) {
    return APP_CHECK_REQUIRED_BY_DEFAULT;
  }

  return process.env.REQUIRE_APP_CHECK !== "false";
};

export const requireFirebaseAuth = async (req: Request, _res: Response, next: NextFunction) => {
  try {
    const authToken = extractBearerToken(req.header("authorization"));
    if (!authToken) {
      throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing Firebase Authorization bearer token.");
    }

    const decoded = await adminAuth.verifyIdToken(authToken, true);

    if (isAppCheckRequired()) {
      const appCheckToken = extractAppCheckToken(req.header("x-firebase-appcheck"));
      if (!appCheckToken) {
        throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing X-Firebase-AppCheck token.");
      }
      await adminAppCheck.verifyToken(appCheckToken);
    }

    req.uid = decoded.uid;
    next();
  } catch (error) {
    next(asApiHttpError(error));
  }
};

export const validateBody = <T>(schema: ZodSchema<T>, payload: unknown): T => {
  try {
    return schema.parse(payload);
  } catch (error) {
    if (error instanceof ZodError) {
      throw new ApiHttpError(400, "INVALID_ARGUMENT", "Invalid request body.", error.flatten());
    }
    throw error;
  }
};

export const validateQuery = <T>(schema: ZodSchema<T>, payload: unknown): T => {
  try {
    return schema.parse(payload);
  } catch (error) {
    if (error instanceof ZodError) {
      throw new ApiHttpError(400, "INVALID_ARGUMENT", "Invalid query parameters.", error.flatten());
    }
    throw error;
  }
};

export const sendError = (res: Response, error: unknown) => {
  const apiError = asApiHttpError(error);
  const payload: ApiError = {
    error: {
      code: apiError.code,
      message: apiError.message,
      details: apiError.details,
    },
  };
  res.status(apiError.status).json(payload);
};
