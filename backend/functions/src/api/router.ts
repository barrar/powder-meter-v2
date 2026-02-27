import cors from "cors";
import express from "express";
import { forecastLocations, forecastStates, getForecastLocation } from "../data/forecastLocations";
import { alertRuleDefaults, forecastQuerySchema, inboxQuerySchema, putAlertRuleSchema, registerDeviceSchema, unregisterDeviceSchema } from "../domain/alertRuleSchema";
import { getForecast } from "../domain/getForecast";
import { getAlertRulesForUser, getInbox, registerDevice, unregisterDevice, upsertAlertRule } from "../domain/userStore";
import { validateBody, validateQuery, requireFirebaseAuth, sendError } from "../utils/http";
import { ApiHttpError } from "../utils/httpErrors";

const MAX_INBOX_LIMIT = 25;

const router = express();

router.use(cors({ origin: true }));
router.use(express.json());

router.get("/health", (_req, res) => {
  res.status(200).json({ ok: true, service: "powder-meter-backend" });
});

router.use("/v1", requireFirebaseAuth);

router.get("/v1/locations", (_req, res) => {
  res.json({
    states: forecastStates,
    locations: forecastLocations,
    defaults: {
      alertRule: alertRuleDefaults,
      maxRulesPerUser: 5,
    },
  });
});

router.get("/v1/forecast", async (req, res) => {
  try {
    const query = validateQuery(forecastQuerySchema, req.query);
    const location = getForecastLocation(query.locationId);
    const forecast = await getForecast(location.id);

    res.json({
      location,
      generatedAt: new Date().toISOString(),
      forecast,
    });
  } catch (error) {
    sendError(res, error);
  }
});

router.get("/v1/alert-rules", async (req, res) => {
  try {
    const uid = req.uid;
    if (!uid) throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing authenticated user.");
    const rules = await getAlertRulesForUser(uid);
    res.json(rules);
  } catch (error) {
    sendError(res, error);
  }
});

router.put("/v1/alert-rules/:ruleId", async (req, res) => {
  try {
    const uid = req.uid;
    if (!uid) throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing authenticated user.");
    const { ruleId } = req.params;
    if (!ruleId || !/^[A-Za-z0-9_-]{1,80}$/.test(ruleId)) {
      throw new ApiHttpError(400, "INVALID_ARGUMENT", "Invalid ruleId.");
    }

    const payload = validateBody(putAlertRuleSchema, req.body);
    const savedRule = await upsertAlertRule(uid, ruleId, payload);
    res.json({ rule: savedRule });
  } catch (error) {
    sendError(res, error);
  }
});

router.get("/v1/alerts/inbox", async (req, res) => {
  try {
    const uid = req.uid;
    if (!uid) throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing authenticated user.");
    const query = validateQuery(inboxQuerySchema, req.query);
    const limit = query.limit ?? MAX_INBOX_LIMIT;
    const data = await getInbox(uid, limit, query.cursor);
    res.json(data);
  } catch (error) {
    sendError(res, error);
  }
});

router.post("/v1/devices/register", async (req, res) => {
  try {
    const uid = req.uid;
    if (!uid) throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing authenticated user.");
    const payload = validateBody(registerDeviceSchema, req.body);
    await registerDevice(uid, payload);
    res.status(204).send();
  } catch (error) {
    sendError(res, error);
  }
});

router.post("/v1/devices/unregister", async (req, res) => {
  try {
    const uid = req.uid;
    if (!uid) throw new ApiHttpError(401, "UNAUTHENTICATED", "Missing authenticated user.");
    const payload = validateBody(unregisterDeviceSchema, req.body);
    await unregisterDevice(uid, payload);
    res.status(204).send();
  } catch (error) {
    sendError(res, error);
  }
});

router.use((error: unknown, _req: express.Request, res: express.Response, _unusedNext: express.NextFunction) => {
  sendError(res, error);
});

export default router;
