import type { Request, Response } from "express";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { ApiHttpError } from "./httpErrors";

const { verifyIdTokenMock, verifyAppCheckTokenMock } = vi.hoisted(() => ({
  verifyIdTokenMock: vi.fn(),
  verifyAppCheckTokenMock: vi.fn(),
}));

vi.mock("./firebase", () => ({
  adminAuth: {
    verifyIdToken: verifyIdTokenMock,
  },
  adminAppCheck: {
    verifyToken: verifyAppCheckTokenMock,
  },
}));

import { requireFirebaseAuth } from "./http";

const createRequest = (headers: Record<string, string | undefined>) =>
  ({
    header: (name: string) => headers[name.toLowerCase()],
    ip: "127.0.0.1",
  }) as unknown as Request;

describe("requireFirebaseAuth", () => {
  beforeEach(() => {
    vi.clearAllMocks();

    process.env.REQUIRE_APP_CHECK = "true";

    verifyIdTokenMock.mockResolvedValue({ uid: "uid-123" });
    verifyAppCheckTokenMock.mockResolvedValue(undefined);
  });

  it("accepts authenticated requests with App Check", async () => {
    const req = createRequest({
      authorization: "Bearer auth-token",
      "x-firebase-appcheck": "appcheck-token",
    });
    const next = vi.fn();

    await requireFirebaseAuth(req, {} as Response, next);

    expect(verifyIdTokenMock).toHaveBeenCalledWith("auth-token", true);
    expect(verifyAppCheckTokenMock).toHaveBeenCalledWith("appcheck-token");
    expect((req as Request & { uid?: string }).uid).toBe("uid-123");
    expect(next).toHaveBeenCalledWith();
  });

  it("returns 401 when auth bearer token is missing", async () => {
    const req = createRequest({
      "x-firebase-appcheck": "appcheck-token",
    });
    const next = vi.fn();

    await requireFirebaseAuth(req, {} as Response, next);

    const error = next.mock.calls[0]?.[0] as ApiHttpError;
    expect(error).toBeInstanceOf(ApiHttpError);
    expect(error.status).toBe(401);
    expect(error.code).toBe("UNAUTHENTICATED");
    expect(error.message).toContain("Authorization");
  });

  it("returns 401 when App Check token is missing", async () => {
    const req = createRequest({
      authorization: "Bearer auth-token",
    });
    const next = vi.fn();

    await requireFirebaseAuth(req, {} as Response, next);

    const error = next.mock.calls[0]?.[0] as ApiHttpError;
    expect(error).toBeInstanceOf(ApiHttpError);
    expect(error.status).toBe(401);
    expect(error.code).toBe("UNAUTHENTICATED");
    expect(error.message).toContain("X-Firebase-AppCheck");
  });

  it("skips App Check verification when disabled by env", async () => {
    process.env.REQUIRE_APP_CHECK = "false";

    const req = createRequest({
      authorization: "Bearer auth-token",
    });
    const next = vi.fn();

    await requireFirebaseAuth(req, {} as Response, next);

    expect(verifyAppCheckTokenMock).not.toHaveBeenCalled();
    expect((req as Request & { uid?: string }).uid).toBe("uid-123");
    expect(next).toHaveBeenCalledWith();
  });
});
