import { adminMessaging } from "../utils/firebase";

type PushPayload = {
  notification?: {
    title?: string;
    body?: string;
  };
};

export const sendPush = async (tokens: string[], payload: PushPayload, data?: Record<string, string>) => {
  if (!tokens.length) {
    return {
      successCount: 0,
      failureCount: 0,
      responses: [],
    };
  }

  const response = await adminMessaging.sendEachForMulticast({
    tokens,
    notification: payload.notification,
    data,
  });

  return {
    successCount: response.successCount,
    failureCount: response.failureCount,
    responses: response.responses,
  };
};
