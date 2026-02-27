const RECAPTCHA_SITEVERIFY_ENDPOINT =
  "https://www.google.com/recaptcha/api/siteverify";

type RecaptchaSiteVerifyResponse = {
  success?: boolean;
  score?: number;
  action?: string;
  hostname?: string;
  challenge_ts?: string;
  "error-codes"?: string[];
};

export type VerifyRecaptchaEnterpriseTokenInput = {
  token: string;
  secretKey: string;
  expectedAction: string;
  minScore: number;
  remoteIp?: string;
};

export type RecaptchaVerificationSuccess = {
  success: true;
  score: number;
  action: string;
  hostname?: string;
  challengeTs?: string;
};

export type RecaptchaVerificationFailure = {
  success: false;
  reason:
    | "network_error"
    | "http_error"
    | "invalid_json"
    | "verification_failed"
    | "action_mismatch"
    | "score_below_threshold";
  status?: number;
  statusText?: string;
  errorCodes?: string[];
  action?: string;
  score?: number;
  hostname?: string;
  cause?: string;
};

export type RecaptchaVerificationResult =
  | RecaptchaVerificationSuccess
  | RecaptchaVerificationFailure;

export const verifyRecaptchaEnterpriseToken = async ({
  token,
  secretKey,
  expectedAction,
  minScore,
  remoteIp,
}: VerifyRecaptchaEnterpriseTokenInput): Promise<RecaptchaVerificationResult> => {
  const params = new URLSearchParams();
  params.set("secret", secretKey);
  params.set("response", token);
  if (remoteIp) {
    params.set("remoteip", remoteIp);
  }

  let response: Response;
  try {
    response = await fetch(RECAPTCHA_SITEVERIFY_ENDPOINT, {
      method: "POST",
      headers: {
        "content-type": "application/x-www-form-urlencoded",
      },
      body: params.toString(),
    });
  } catch (error) {
    return {
      success: false,
      reason: "network_error",
      cause: error instanceof Error ? error.message : String(error),
    };
  }

  if (!response.ok) {
    return {
      success: false,
      reason: "http_error",
      status: response.status,
      statusText: response.statusText,
    };
  }

  let payload: RecaptchaSiteVerifyResponse;
  try {
    payload = (await response.json()) as RecaptchaSiteVerifyResponse;
  } catch (error) {
    return {
      success: false,
      reason: "invalid_json",
      cause: error instanceof Error ? error.message : String(error),
    };
  }

  if (!payload.success) {
    return {
      success: false,
      reason: "verification_failed",
      errorCodes: payload["error-codes"],
      action: payload.action,
      score: payload.score,
      hostname: payload.hostname,
    };
  }

  const responseAction = payload.action ?? "";
  if (responseAction !== expectedAction) {
    return {
      success: false,
      reason: "action_mismatch",
      action: responseAction,
      score: payload.score,
      hostname: payload.hostname,
    };
  }

  const responseScore =
    typeof payload.score === "number" ? payload.score : Number.NaN;
  if (!Number.isFinite(responseScore) || responseScore < minScore) {
    return {
      success: false,
      reason: "score_below_threshold",
      score: payload.score,
      action: responseAction,
      hostname: payload.hostname,
    };
  }

  return {
    success: true,
    score: responseScore,
    action: responseAction,
    hostname: payload.hostname,
    challengeTs: payload.challenge_ts,
  };
};
