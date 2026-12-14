---
---

{%- include assigned -%}
{%- include contact/captcha -%}

document.addEventListener("DOMContentLoaded", () => {
  const form = document.getElementById("contactForm");
  if (!form) return;

  const submitButton = document.getElementById("submitButton");
  const endpoint = {{ captcha_apps_script_url | jsonify }}; // URL Google Apps Script

  // anti-robot settings (_config/integrations.ts -> services.captcha)
  const CAPTCHA = {
    provider: {{ captcha_provider | jsonify }}, // "fraud_defense" | "turnstile"
    type: {{ captcha_type | jsonify }},         // "score" | "checkbox" | "legacy" | "widget"
    siteKey: {{ captcha_site_key | jsonify }},
    action: {{ captcha_action | jsonify }}
  };

  const TEXT = {
    buttonText: {{ contact.button.text | default: 'Send!' | jsonify }},
    sending: {{ contact.message.status | default: 'Sending...Wait' | jsonify }},
    minChars: {{ contact.message.characters.min | default: 50 | jsonify }},
    shortTitle: {{ contact.message.characters.warning.title | default: 'Warning' | jsonify }},
    shortContent: {{ contact.message.characters.warning.content | default: 'The message must have at least 50 characters.' | jsonify }},
    successTitle: {{ contact.message.success.title | default: 'Message Sent' | jsonify }},
    successContent: {{ contact.message.success.content | default: 'Your message has been sent successfully!' | jsonify }},
    errorTitle: {{ contact.message.error.title | default: 'Error' | jsonify }},
    errorContent: {{ contact.message.error.content | default: 'Something went wrong while sending your message.' | jsonify }},
    captchaWarningTitle: {{ contact.captcha.warning.title | default: contact.recaptcha.warning.title | default: 'Warning' | jsonify }},
    captchaWarningContent: {{ contact.captcha.warning.content | default: contact.recaptcha.warning.content | default: 'Please complete the anti-robot verification.' | jsonify }},
    captchaFail: {{ contact.captcha.fail | default: contact.recaptcha.fail | default: 'Verification failed. Please reload the page and try again.' | jsonify }},
    captchaError: {{ contact.captcha.error | default: contact.recaptcha.error | default: 'An error occurred while sending the message. Please try again.' | jsonify }},
    rateLimit: {{ contact.captcha.rate_limit | default: 'You have just sent a message. Please wait a minute and try again.' | jsonify }}
  };

  // get modal
  function showModal(title, message, type = 'success') {
    const modalEl = document.getElementById('contactMessageModal');
    if (!modalEl) return;
    const modalTitle = modalEl.querySelector('.modal-title');
    const modalBody = modalEl.querySelector('.modal-body');
    const modalContent = modalEl.querySelector('.modal-content');

    modalContent.classList.remove('contact-message-success', 'contact-message-error', 'contact-message-warning');

    // Apply the color according to the type
    if (type === 'success') {
      modalContent.classList.add('contact-message-success');
    } else if (type === 'error') {
      modalContent.classList.add('contact-message-error');
    } else if (type === 'warning') {
      modalContent.classList.add('contact-message-warning');
    }

    modalTitle.innerHTML = title;
    modalBody.innerHTML = message;

    bootstrap.Modal.getOrCreateInstance(modalEl).show();
  }

  /* captcha adapter
  # ------------------------------------------------------------------------------------------------
  */
  const captcha = {
    // true when the user must interact with a widget (checkbox / Turnstile)
    interactive: CAPTCHA.type !== "score",

    async getToken() {
      switch (CAPTCHA.type) {
        case "score": {
          // Google Cloud Fraud Defense, score-based key (invisible)
          const enterprise = window.grecaptcha && window.grecaptcha.enterprise;
          if (!enterprise) throw new Error("captcha-not-loaded");
          await new Promise((resolve) => enterprise.ready(resolve));
          return enterprise.execute(CAPTCHA.siteKey, { action: CAPTCHA.action });
        }
        case "checkbox": {
          // Google Cloud Fraud Defense, checkbox key
          const enterprise = window.grecaptcha && window.grecaptcha.enterprise;
          if (!enterprise) throw new Error("captcha-not-loaded");
          return enterprise.getResponse();
        }
        case "legacy": {
          // DEPRECATED: head.google.recaptcha.pubkey (reCAPTCHA v2 api.js)
          if (!window.grecaptcha) throw new Error("captcha-not-loaded");
          return window.grecaptcha.getResponse();
        }
        case "widget": {
          // Cloudflare Turnstile
          const field = form.querySelector('[name="cf-turnstile-response"]');
          if (!window.turnstile && !field) throw new Error("captcha-not-loaded");
          return field ? field.value : "";
        }
        default:
          return "";
      }
    },

    reset() {
      try {
        if (CAPTCHA.type === "checkbox" && window.grecaptcha && window.grecaptcha.enterprise) {
          window.grecaptcha.enterprise.reset();
        } else if (CAPTCHA.type === "legacy" && window.grecaptcha) {
          window.grecaptcha.reset();
        } else if (CAPTCHA.type === "widget" && window.turnstile) {
          window.turnstile.reset("#cf-turnstile");
        }
      } catch (err) {
        console.warn("[contact] captcha reset failed:", err);
      }
    }
  };

  // Maps the Apps Script answer to a message. Also understands the old script (v1),
  // which only returned { result: 'error', debug: '...' }.
  function errorMessage(result) {
    const code = (result && result.code) || "";
    const debug = String((result && (result.debug || result.message)) || "");

    if (code === "captcha" || /captcha|turnstile|fraud defense|token/i.test(debug)) return TEXT.captchaFail;
    if (code === "rate_limit" || /wait/i.test(debug)) return TEXT.rateLimit;
    if (code === "validation") return TEXT.errorContent;
    return TEXT.captchaError;
  }

  form.addEventListener("submit", async (e) => {
    e.preventDefault();

    const textarea = document.getElementById('textMessage');
    if (!textarea) return;
    if (textarea.value.trim().length < Number(TEXT.minChars)) {
      showModal(TEXT.shortTitle, TEXT.shortContent, "warning");
      return;
    }

    submitButton.disabled = true;
    submitButton.textContent = TEXT.sending;

    try {
      let token = "";
      try {
        token = await captcha.getToken();
      } catch (err) {
        console.error("[contact] captcha error:", err);
        showModal(TEXT.errorTitle, TEXT.captchaFail, "error");
        return;
      }

      if (!token) {
        if (captcha.interactive) {
          showModal(TEXT.captchaWarningTitle, TEXT.captchaWarningContent, "warning");
        } else {
          showModal(TEXT.errorTitle, TEXT.captchaFail, "error");
        }
        return;
      }

      const formData = new FormData(form);
      const data = {
        name: formData.get("name") || "",
        email: formData.get("email") || "",
        message: formData.get("message") || "",
        page_url: window.location.href,
        captcha_provider: CAPTCHA.provider,
        captcha_token: token
      };
      // field names understood by the old Apps Script (v1)
      if (CAPTCHA.provider === "turnstile") {
        data["cf-turnstile-response"] = token;
      } else {
        data["g-recaptcha-response"] = token;
      }

      let result = null;
      try {
        const response = await fetch(endpoint, {
          method: "POST",
          headers: {
            "Content-Type": "text/plain;charset=utf-8"
          },
          body: JSON.stringify(data)
        });
        result = await response.json();
      } catch (err) {
        console.error("[contact] request failed:", err);
      }

      if (result && result.result === "success") {
        form.reset();
        showModal(TEXT.successTitle, TEXT.successContent, "success");
      } else {
        if (result) console.error("[contact] Apps Script error:", result.code || "", result.debug || result.message || "");
        showModal(TEXT.errorTitle, errorMessage(result), "error");
      }

    } finally {
      // tokens are single-use: always get a fresh one for the next attempt
      captcha.reset();
      submitButton.disabled = false;
      submitButton.textContent = TEXT.buttonText;
    }
  });
});
