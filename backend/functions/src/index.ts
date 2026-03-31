import { onRequest } from "firebase-functions/v2/https";
import router from "./api/router";
import { evaluateAlerts } from "./jobs/evaluateAlerts";
import { refreshMtBachelorForecastCache } from "./jobs/refreshMtBachelorForecastCache";

export const api = onRequest(
  {
    region: process.env.POWDER_METER_REGION ?? "us-central1",
    cors: true,
    invoker: "public",
    timeoutSeconds: 120,
    memory: "512MiB",
  },
  router,
);

export { evaluateAlerts };
export { refreshMtBachelorForecastCache };
