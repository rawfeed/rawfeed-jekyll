/**
 * GOOGLE APPS SCRIPT - RAWFEED CONTACT FORM (v2)
 * Anti-robot: Google Cloud Fraud Defense (reCAPTCHA) or Cloudflare Turnstile
 * by William C. Canin
 *
 * Script Properties (Project Settings > Script Properties):
 *
 *   CAPTCHA_PROVIDER            "fraud_defense" or "turnstile"
 *                               (optional when only one provider is configured)
 *
 *   Google Cloud Fraud Defense - option A (recommended, CreateAssessment):
 *     FRAUD_DEFENSE_PROJECT_ID  Google Cloud project ID
 *     FRAUD_DEFENSE_API_KEY     API key restricted to the "reCAPTCHA Enterprise API"
 *     FRAUD_DEFENSE_SITE_KEY    Key ID (same value as site_key in _data/screen/head.yml)
 *
 *   Google Cloud Fraud Defense - option B (legacy SiteVerify):
 *     FRAUD_DEFENSE_SECRET_KEY  Legacy secret key (RECAPTCHA_SECRET_KEY is also accepted)
 *
 *   Cloudflare Turnstile:
 *     TURNSTILE_SECRET_KEY      Turnstile secret key
 *
 * After any change to this code: Deploy > Manage deployments > Edit > Version: New version.
 */

// ---------------------------------------------------------------------------
// SETTINGS - edit these constants
// ---------------------------------------------------------------------------
const TO_ADDRESS = "example@mail.com";                          // who receives the messages
const SITE = "https://example.com";                             // your site URL
const LOGO_URL = "https://example.com/assets/images/logo.png";  // "" to hide the logo
const MINIMUM_MESSAGE = 50;                                     // same as contact.message.characters.min
const MAXIMUM_MESSAGE = 5000;
const EXPECTED_ACTION = "contact";                              // same as the captcha "action" in head.yml
const MIN_SCORE = 0.5;                                          // Fraud Defense: 0.0 (bot) ... 1.0 (human)
const ALLOWED_HOSTNAMES = ["example.com", "localhost"];         // subdomains included; [] disables the check
const RATE_LIMIT_SECONDS = 60;                                  // one message per e-mail address per period
const MAX_MESSAGES_PER_MINUTE = 20;                             // all senders together (stops floods of new addresses)
const DATE_LOCALE = "en-US";                                    // e.g. "pt-BR"

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
const props = PropertiesService.getScriptProperties();

function getProp(name) {
  const value = props.getProperty(name);
  return value ? String(value).trim() : "";
}

/** Throws an error carrying a code that the front-end understands. */
function fail(code, message) {
  const err = new Error(message);
  err.code = code;
  throw err;
}

function jsonResponse(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}

/** HTML sanitization and header injection prevention. */
function sanitize(str, isHeader = false) {
  if (!str) return "";
  let clean = String(str).trim();
  if (isHeader) clean = clean.replace(/[\r\n]/g, "");
  return clean.replace(/[&<>"']/g, function (m) {
    return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#039;" }[m];
  });
}

function stripLineBreaks(str) {
  return String(str || "").replace(/[\r\n]+/g, " ").trim();
}

// Only plain characters: no "?", "&" or "=", so the address cannot add fields to a mailto: link.
function isValidEmail(email) {
  return email.length <= 254 && /^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$/.test(email);
}

function isAllowedHostname(hostname) {
  if (!ALLOWED_HOSTNAMES.length) return true;
  if (!hostname) return false;
  const host = String(hostname).toLowerCase();
  return ALLOWED_HOSTNAMES.some(function (allowed) {
    const a = String(allowed).toLowerCase();
    return host === a || host.endsWith("." + a);
  });
}

function fetchJson(url, options) {
  const response = UrlFetchApp.fetch(url, Object.assign({ muteHttpExceptions: true }, options));
  let body = {};
  try {
    body = JSON.parse(response.getContentText());
  } catch (e) {
    body = {};
  }
  return { status: response.getResponseCode(), body: body };
}

// ---------------------------------------------------------------------------
// Provider selection (decided by the server, never by the browser)
// ---------------------------------------------------------------------------
function fraudDefenseLegacySecret() {
  return getProp("FRAUD_DEFENSE_SECRET_KEY") || getProp("RECAPTCHA_SECRET_KEY");
}

/** "assessment", "siteverify" or "" (not configured). */
function fraudDefenseMode() {
  if (getProp("FRAUD_DEFENSE_PROJECT_ID") && getProp("FRAUD_DEFENSE_API_KEY") && getProp("FRAUD_DEFENSE_SITE_KEY")) {
    return "assessment";
  }
  if (fraudDefenseLegacySecret()) return "siteverify";
  return "";
}

function resolveProvider() {
  const explicit = getProp("CAPTCHA_PROVIDER").toLowerCase();
  if (explicit) {
    if (explicit !== "fraud_defense" && explicit !== "turnstile") {
      fail("server", 'Invalid CAPTCHA_PROVIDER "' + explicit + '". Use "fraud_defense" or "turnstile".');
    }
    return explicit;
  }
  const hasFraudDefense = fraudDefenseMode() !== "";
  const hasTurnstile = getProp("TURNSTILE_SECRET_KEY") !== "";
  if (hasFraudDefense && hasTurnstile) {
    fail("server", "Both providers are configured. Set the CAPTCHA_PROVIDER script property.");
  }
  if (hasFraudDefense) return "fraud_defense";
  if (hasTurnstile) return "turnstile";
  fail("server", "No captcha configured in Script Properties.");
}

// ---------------------------------------------------------------------------
// Cloudflare Turnstile
// ---------------------------------------------------------------------------
function validateTurnstile(token) {
  const secret = getProp("TURNSTILE_SECRET_KEY");
  if (!secret) fail("server", "TURNSTILE_SECRET_KEY is not set.");

  const res = fetchJson("https://challenges.cloudflare.com/turnstile/v0/siteverify", {
    method: "post",
    payload: { secret: secret, response: token }
  });
  const body = res.body;

  if (res.status !== 200 || body.success !== true) {
    const codes = (body["error-codes"] || []).join(", ") || "HTTP " + res.status;
    fail("captcha", "Turnstile validation failed (" + codes + ").");
  }
  // Cloudflare test keys always answer with hostname "example.com".
  const testingKey = body.metadata && body.metadata.result_with_testing_key === true;
  if (!testingKey && !isAllowedHostname(body.hostname)) {
    fail("captcha", "Turnstile hostname not allowed: " + body.hostname);
  }
  if (body.action && EXPECTED_ACTION && body.action !== EXPECTED_ACTION) {
    fail("captcha", "Turnstile action mismatch: " + body.action);
  }
  return "Cloudflare Turnstile";
}

// ---------------------------------------------------------------------------
// Google Cloud Fraud Defense
// ---------------------------------------------------------------------------
function checkScore(score) {
  if (typeof score === "number" && score < MIN_SCORE) {
    fail("captcha", "Fraud Defense score too low (" + score + " < " + MIN_SCORE + ").");
  }
}

/** Option A - CreateAssessment (recommended by Google). */
function validateFraudDefenseAssessment(token) {
  const projectId = getProp("FRAUD_DEFENSE_PROJECT_ID");
  const apiKey = getProp("FRAUD_DEFENSE_API_KEY");
  const siteKey = getProp("FRAUD_DEFENSE_SITE_KEY");

  const url = "https://recaptchaenterprise.googleapis.com/v1/projects/" +
    encodeURIComponent(projectId) + "/assessments?key=" + encodeURIComponent(apiKey);

  const res = fetchJson(url, {
    method: "post",
    contentType: "application/json",
    payload: JSON.stringify({ event: { token: token, siteKey: siteKey, expectedAction: EXPECTED_ACTION } })
  });
  const body = res.body;

  if (res.status !== 200) {
    const detail = (body.error && body.error.message) || "unknown error";
    fail("server", "Fraud Defense API error (HTTP " + res.status + "): " + detail);
  }

  const tp = body.tokenProperties || {};
  if (tp.valid !== true) {
    fail("captcha", "Fraud Defense token invalid (" + (tp.invalidReason || "unknown") + ").");
  }
  if (tp.action && EXPECTED_ACTION && tp.action !== EXPECTED_ACTION) {
    fail("captcha", "Fraud Defense action mismatch: " + tp.action);
  }
  if (!isAllowedHostname(tp.hostname)) {
    fail("captcha", "Fraud Defense hostname not allowed: " + tp.hostname);
  }
  checkScore(body.riskAnalysis ? body.riskAnalysis.score : undefined);
  return "Google Cloud Fraud Defense";
}

/** Option B - legacy SiteVerify (legacy secret key). */
function validateFraudDefenseLegacy(token) {
  const res = fetchJson("https://www.google.com/recaptcha/api/siteverify", {
    method: "post",
    payload: { secret: fraudDefenseLegacySecret(), response: token }
  });
  const body = res.body;

  if (res.status !== 200 || body.success !== true) {
    const codes = (body["error-codes"] || []).join(", ") || "HTTP " + res.status;
    fail("captcha", "Fraud Defense (SiteVerify) validation failed (" + codes + ").");
  }
  if (!isAllowedHostname(body.hostname)) {
    fail("captcha", "Fraud Defense hostname not allowed: " + body.hostname);
  }
  if (body.action && EXPECTED_ACTION && body.action !== EXPECTED_ACTION) {
    fail("captcha", "Fraud Defense action mismatch: " + body.action);
  }
  checkScore(body.score);
  return "Google Cloud Fraud Defense (SiteVerify)";
}

function validateFraudDefense(token) {
  const mode = fraudDefenseMode();
  if (mode === "assessment") return validateFraudDefenseAssessment(token);
  if (mode === "siteverify") return validateFraudDefenseLegacy(token);
  fail("server", "Fraud Defense is not configured in Script Properties.");
}

// ---------------------------------------------------------------------------
// Rate limit (CacheService entries expire on their own)
// ---------------------------------------------------------------------------
function rateLimitKey(email) {
  const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, email.toLowerCase());
  return "rl_" + Utilities.base64EncodeWebSafe(digest);
}

// Lowercase, and without "+tag" in the local part, so aliases share one limit.
function normalizeEmail(email) {
  const at = email.lastIndexOf("@");
  const local = email.slice(0, at).toLowerCase().split("+")[0];
  return local + email.slice(at).toLowerCase();
}

// Checks and reserves a slot under a script lock, so parallel requests cannot all pass the check.
// The slot is reserved before the captcha check; a failed attempt also waits, which is intended.
function reserveRateLimit(email) {
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    const cache = CacheService.getScriptCache();
    const key = rateLimitKey(normalizeEmail(email));
    if (cache.get(key)) {
      fail("rate_limit", "Please wait " + RATE_LIMIT_SECONDS + " seconds before sending another message.");
    }

    const minuteKey = "rawfeed_contact_min_" + Math.floor(Date.now() / 60000);
    const sentThisMinute = Number(cache.get(minuteKey) || 0);
    if (sentThisMinute >= MAX_MESSAGES_PER_MINUTE) {
      fail("rate_limit", "The form is busy right now. Please try again in a minute.");
    }

    cache.put(minuteKey, String(sentThisMinute + 1), 120);
    cache.put(key, "1", RATE_LIMIT_SECONDS);
  } finally {
    lock.releaseLock();
  }
}

// ---------------------------------------------------------------------------
// E-mail body
// ---------------------------------------------------------------------------
function formatMessage(message) {
  const escapedContent = sanitize(message);
  const codeBlocks = [];
  const placeholder = "___CODE_BLOCK_";

  let cleanMessage = escapedContent.replace(/```([\s\S]+?)```/g, function (match, code) {
    const id = codeBlocks.length;
    codeBlocks.push(
      '<pre style="background: #f6f8fa; color: #24292e; padding: 15px; border-radius: 6px; overflow-x: auto; ' +
      "font-family: 'Fira Code','Consolas',SFMono-Regular, SF Mono, Menlo, monospace; font-size: 15px; " +
      'line-height: 1.85; border: 1px solid #a1a2a7; border-bottom: 3px solid #a1a2a7;">' + code.trim() + "</pre>"
    );
    return placeholder + id + "___";
  });

  cleanMessage = cleanMessage.replace(/\n/g, "<br>");
  codeBlocks.forEach(function (block, index) {
    // A function as replacement: "$&", "$'" and "$$" in the message are not special here.
    cleanMessage = cleanMessage.replace(placeholder + index + "___", function () { return block; });
  });
  return cleanMessage;
}

function buildHtmlBody(fields) {
  const now = new Date();
  const siteHost = SITE.replace(/^https?:\/\//, "");
  return `
    <div style="font-family: sans-serif; color: #333; max-width: 820px; border: 1px solid #eee; padding: 20px;">
      ${LOGO_URL ? `
      <div style="text-align: center; margin-bottom: 20px;">
        <img src="${LOGO_URL}" alt="Logo" style="width: 150px; padding: 10px; border-radius: 50%; border: 1px solid #ddd;">
      </div>` : ""}
      <div style="margin-top: 20px;">
        <p><b>Name:</b> ${fields.name}</p>
        <p><b>From:</b> <a href="mailto:${encodeURIComponent(fields.email)}">${fields.email}</a></p>
        <p><b>Message:</b></p>
        <div style="background: #fff; font-size: 15px; color: black; padding: 15px; border-radius: 5px;">
          ${fields.message}
        </div>
      </div>
      <footer style="margin-top: 30px; font-size: 12px; color: #888; border-top: 1px solid #eee; padding-top: 10px;">
        This is an automated email sent by your form ${fields.pageUrl} using ${fields.antiRobot} + Google Apps Script.<br>
        &copy; ${now.getFullYear()} ${sanitize(siteHost)} - ${now.toLocaleString(DATE_LOCALE)} -
        <b>${fields.locationInfo}</b>
      </footer>
    </div>`;
}

// ---------------------------------------------------------------------------
// Web app entry points
// ---------------------------------------------------------------------------
function doPost(e) {
  try {
    const contents = e && e.postData ? e.postData.contents : null;
    if (!contents) fail("validation", "No data received.");

    let data;
    try {
      data = JSON.parse(contents);
    } catch (err) {
      fail("validation", "Invalid JSON.");
    }

    // 1. Form fields
    const rawName = stripLineBreaks(data.name).slice(0, 100);
    const rawEmail = stripLineBreaks(data.email);
    const message = String(data.message || "").trim();

    if (!rawName || !rawEmail || !message) fail("validation", "Missing form data.");
    if (!isValidEmail(rawEmail)) fail("validation", "Invalid e-mail address.");
    if (message.length < MINIMUM_MESSAGE) fail("validation", "Message too short.");
    if (message.length > MAXIMUM_MESSAGE) fail("validation", "Message too long.");

    // 2. Anti-spam rate limit (reserved before spending a captcha verification)
    reserveRateLimit(rawEmail);

    // 3. Anti-robot verification
    const provider = resolveProvider();
    const clientProvider = String(data.captcha_provider || "").toLowerCase();
    if (clientProvider && clientProvider !== provider) {
      fail("server", 'Provider mismatch: the site uses "' + clientProvider + '" but this script uses "' + provider + '".');
    }

    const token = data.captcha_token || data["g-recaptcha-response"] || data["cf-turnstile-response"] || data.turnstileToken;
    if (!token) fail("captcha", "Captcha token missing.");

    const antiRobot = provider === "turnstile" ? validateTurnstile(token) : validateFraudDefense(token);

    // 4. Send
    if (MailApp.getRemainingDailyQuota() < 1) fail("quota", "Daily e-mail quota reached.");

    const rawPageUrl = String(data.page_url || "").slice(0, 200);
    const pageUrl = /^https?:\/\//i.test(rawPageUrl) ? sanitize(rawPageUrl, true) : sanitize(SITE);

    MailApp.sendEmail({
      to: TO_ADDRESS,
      subject: "Message from: " + rawName + " (" + SITE + ")",
      htmlBody: buildHtmlBody({
        name: sanitize(rawName, true),
        email: sanitize(rawEmail, true),
        message: formatMessage(message),
        pageUrl: pageUrl,
        antiRobot: antiRobot,
        locationInfo: sanitize(String(data.location_info || "").slice(0, 100), true) || "Unknown"
      }),
      replyTo: rawEmail
    });

    return jsonResponse({ result: "success" });

  } catch (err) {
    // Details go to the Apps Script log only. The client gets the code and a message it can show.
    console.error(err);
    const code = err.code || "server";
    const message = code === "server" ? "Unexpected error. Please try again later." : err.message;
    return jsonResponse({ result: "error", code: code, message: message });
  }
}

/** Open the /exec URL in the browser to check that the deployment is alive. */
function doGet() {
  return jsonResponse({ result: "ok" });
}

/**
 * Run this function once from the editor (Run > testConfiguration):
 * it asks for the permissions and lists what is missing in the Logs.
 */
function testConfiguration() {
  const problems = [];

  if (/example\.com/.test(TO_ADDRESS + SITE)) problems.push("Edit the TO_ADDRESS and SITE constants.");

  let provider = "";
  try {
    provider = resolveProvider();
  } catch (err) {
    problems.push(err.message);
  }

  if (provider === "fraud_defense") {
    const mode = fraudDefenseMode();
    Logger.log("Fraud Defense mode: " + (mode || "not configured"));
    if (mode === "siteverify") {
      Logger.log("Tip: set FRAUD_DEFENSE_PROJECT_ID, FRAUD_DEFENSE_API_KEY and FRAUD_DEFENSE_SITE_KEY to use CreateAssessment.");
    }
    if (!mode) problems.push("Set the Fraud Defense script properties (option A or B).");
  }
  if (provider === "turnstile" && !getProp("TURNSTILE_SECRET_KEY")) {
    problems.push("Set TURNSTILE_SECRET_KEY.");
  }

  Logger.log("Provider: " + (provider || "none"));
  Logger.log("Remaining daily e-mail quota: " + MailApp.getRemainingDailyQuota());
  Logger.log(problems.length ? "PROBLEMS:\n- " + problems.join("\n- ") : "Everything looks fine. Now deploy it as a Web app.");
}
