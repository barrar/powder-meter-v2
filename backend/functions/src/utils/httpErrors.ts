import type { ApiErrorCode } from "../types/contracts";

export class ApiHttpError extends Error {
  readonly status: number;
  readonly code: ApiErrorCode;
  readonly details?: unknown;

  constructor(status: number, code: ApiErrorCode, message: string, details?: unknown) {
    super(message);
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const asApiHttpError = (error: unknown): ApiHttpError => {
  if (error instanceof ApiHttpError) return error;

  if (error instanceof Error) {
    return new ApiHttpError(500, "INTERNAL", error.message);
  }

  return new ApiHttpError(500, "INTERNAL", "Unexpected server error");
};
