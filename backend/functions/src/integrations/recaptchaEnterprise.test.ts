import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { verifyRecaptchaEnterpriseToken } from "./recaptchaEnterprise";

describe("verifyRecaptchaEnterpriseToken", () => {
  const fetchMock = vi.fn<typeof fetch>();

  beforeEach(() => {
    vi.stubGlobal("fetch", fetchMock);
  });

  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it("returns success when the token passes verification", async () => {
    fetchMock.mockResolvedValueOnce(
      new Response(
        JSON.stringify({
          success: true,
          score: 0.9,
          action: "api_request",
          hostname: "powder-meter.example.web.app",
        }),
        { status: 200 },
      ),
    );

    const result = await verifyRecaptchaEnterpriseToken({
      token: "token-123",
      secretKey: "secret-123",
      expectedAction: "api_request",
      minScore: 0.5,
    });

    expect(result).toEqual({
      success: true,
      score: 0.9,
      action: "api_request",
      hostname: "powder-meter.example.web.app",
      challengeTs: undefined,
    });
    expect(fetchMock).toHaveBeenCalledTimes(1);
  });

  it("rejects when score is below threshold", async () => {
    fetchMock.mockResolvedValueOnce(
      new Response(
        JSON.stringify({
          success: true,
          score: 0.2,
          action: "api_request",
        }),
        { status: 200 },
      ),
    );

    const result = await verifyRecaptchaEnterpriseToken({
      token: "token-123",
      secretKey: "secret-123",
      expectedAction: "api_request",
      minScore: 0.5,
    });

    expect(result).toEqual({
      success: false,
      reason: "score_below_threshold",
      score: 0.2,
      action: "api_request",
      hostname: undefined,
    });
  });

  it("rejects when action does not match", async () => {
    fetchMock.mockResolvedValueOnce(
      new Response(
        JSON.stringify({
          success: true,
          score: 0.9,
          action: "unexpected_action",
        }),
        { status: 200 },
      ),
    );

    const result = await verifyRecaptchaEnterpriseToken({
      token: "token-123",
      secretKey: "secret-123",
      expectedAction: "api_request",
      minScore: 0.5,
    });

    expect(result).toEqual({
      success: false,
      reason: "action_mismatch",
      action: "unexpected_action",
      score: 0.9,
      hostname: undefined,
    });
  });

  it("rejects when siteverify returns failure", async () => {
    fetchMock.mockResolvedValueOnce(
      new Response(
        JSON.stringify({
          success: false,
          "error-codes": ["invalid-input-response"],
        }),
        { status: 200 },
      ),
    );

    const result = await verifyRecaptchaEnterpriseToken({
      token: "token-123",
      secretKey: "secret-123",
      expectedAction: "api_request",
      minScore: 0.5,
    });

    expect(result).toEqual({
      success: false,
      reason: "verification_failed",
      errorCodes: ["invalid-input-response"],
      action: undefined,
      score: undefined,
      hostname: undefined,
    });
  });
});
