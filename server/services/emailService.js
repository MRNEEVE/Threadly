import nodemailer from 'nodemailer';
import dns from 'dns';

// Ensure IPv4 lookup takes precedence to prevent ENETUNREACH / ETIMEDOUT on IPv6
if (dns && typeof dns.setDefaultResultOrder === 'function') {
  dns.setDefaultResultOrder('ipv4first');
}

const SMTP_CONNECTION_TIMEOUT_MS = 5000;
const SMTP_GREETING_TIMEOUT_MS = 5000;
const SMTP_SOCKET_TIMEOUT_MS = 7000;
const RESEND_TIMEOUT_MS = 7000;

/**
 * Service to handle sending emails (e.g. 2FA verification codes, password resets)
 * Supports HTTPS Resend API (port 443, Railway-friendly) and SMTP with strict timeouts.
 */

export const isEmailConfigured = () => {
  const resendKey = (process.env.RESEND_API_KEY || '').trim();
  const user = process.env.EMAIL_USER || process.env.SMTP_USER;
  const pass = process.env.EMAIL_PASS || process.env.SMTP_PASS;
  return Boolean(resendKey || (user && pass));
};

export const getTransporter = () => {
  const user = process.env.EMAIL_USER || process.env.SMTP_USER;
  const pass = process.env.EMAIL_PASS || process.env.SMTP_PASS;

  if (!user || !pass) {
    return null;
  }

  // Gmail SMTP with explicit port 587, IPv4, and strict timeouts
  const host = process.env.SMTP_HOST || 'smtp.gmail.com';
  const port = Number(process.env.SMTP_PORT) || 587;
  const secure = process.env.SMTP_SECURE === 'true' || port === 465;

  return nodemailer.createTransport({
    host,
    port,
    secure,
    auth: { user, pass },
    connectionTimeout: SMTP_CONNECTION_TIMEOUT_MS,
    greetingTimeout: SMTP_GREETING_TIMEOUT_MS,
    socketTimeout: SMTP_SOCKET_TIMEOUT_MS,
    tls: {
      rejectUnauthorized: process.env.NODE_ENV === 'production',
    },
  });
};

async function sendViaResend({ from, to, subject, text, html }) {
  const apiKey = (process.env.RESEND_API_KEY || '').trim();
  if (!apiKey) return { attempted: false, sent: false };

  try {
    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from,
        to: [to],
        subject,
        text,
        html,
      }),
      signal: AbortSignal.timeout(RESEND_TIMEOUT_MS),
    });

    if (!response.ok) {
      const errBody = await response.text().catch(() => '');
      return {
        attempted: true,
        sent: false,
        error: `Resend HTTP ${response.status}${errBody ? `: ${errBody}` : ''}`,
      };
    }

    return { attempted: true, sent: true };
  } catch (err) {
    return {
      attempted: true,
      sent: false,
      error: `Resend error: ${err?.message || 'Request failed'}`,
    };
  }
}

async function deliverEmail({
  toEmail,
  subject,
  text,
  html,
  code,
  logTag,
  smtpFromLabel,
}) {
  const resendKey = (process.env.RESEND_API_KEY || '').trim();
  const smtpUser = process.env.EMAIL_USER || process.env.SMTP_USER;
  const smtpPass = process.env.EMAIL_PASS || process.env.SMTP_PASS;

  // 1. Prefer Resend HTTPS API (port 443) when RESEND_API_KEY is configured
  if (resendKey) {
    const resendFrom =
      process.env.RESEND_FROM ||
      process.env.EMAIL_FROM ||
      'Threadly Support <onboarding@resend.dev>';
    const resendResult = await sendViaResend({
      from: resendFrom,
      to: toEmail,
      subject,
      text,
      html,
    });
    if (resendResult.sent) {
      console.log(`[Email Service] Successfully sent ${logTag} via Resend to ${toEmail}`);
      return { sent: true, provider: 'resend' };
    }
    console.error(`[Email Service] ${resendResult.error}`);
    // If SMTP is not configured alongside Resend, fall through cleanly to console fallback
    if (!smtpUser || !smtpPass) {
      console.log(`[${logTag}] Code for ${toEmail}: ${code}`);
      return {
        sent: false,
        simulated: true,
        error: resendResult.error,
      };
    }
  }

  // 2. Fall back to SMTP when EMAIL_USER / EMAIL_PASS are configured
  if (!smtpUser || !smtpPass) {
    console.log(`\n======================================================`);
    console.log(`[EMAIL NOTICE] SMTP not configured in .env`);
    console.log(`[${logTag}] Code for ${toEmail}: ${code}`);
    console.log(`======================================================\n`);
    return {
      sent: false,
      simulated: true,
      error: 'Email service not configured in environment.',
    };
  }

  const fromAddress =
    process.env.EMAIL_FROM || `"${smtpFromLabel}" <${smtpUser}>`;

  let transporter = null;
  try {
    transporter = getTransporter();
    if (!transporter) {
      console.log(`[${logTag}] Code for ${toEmail}: ${code}`);
      return {
        sent: false,
        simulated: true,
        error: 'Transporter creation failed',
      };
    }

    await Promise.race([
      transporter.sendMail({
        from: fromAddress,
        to: toEmail,
        subject,
        text,
        html,
      }),
      new Promise((_, reject) =>
        setTimeout(
          () => reject(new Error('SMTP connection timed out (8s limit)')),
          8000
        )
      ),
    ]);

    console.log(`[Email Service] Successfully sent ${logTag} to ${toEmail}`);
    return { sent: true, provider: 'smtp' };
  } catch (err) {
    console.error(
      `[Email Service] Failed to send ${logTag} to ${toEmail}: ${err.message}`
    );
    console.log(`[${logTag}] Code for ${toEmail}: ${code}`);
    return {
      sent: false,
      simulated: true,
      error: `Failed to send email: ${err.message}`,
    };
  } finally {
    try {
      transporter?.close();
    } catch {
      // ignore close errors
    }
  }
}

/**
 * Send 2FA Verification code to user's email
 * @param {string} toEmail - Recipient email address
 * @param {string} code - 6-digit verification code
 * @param {string} userName - Optional user display name
 * @returns {Promise<{ sent: boolean, error?: string, simulated?: boolean }>}
 */
export const send2FACode = async (toEmail, code, userName = '') => {
  const htmlContent = `
    <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; max-width: 520px; margin: 0 auto; padding: 32px 24px; background-color: #ffffff; border-radius: 16px; border: 1px solid #e5e7eb; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05);">
      <div style="text-align: center; margin-bottom: 28px;">
        <h1 style="color: #1e3a2f; font-size: 26px; font-weight: 800; letter-spacing: -0.5px; margin: 0;">Threadly</h1>
        <p style="color: #6b7280; font-size: 13px; margin: 4px 0 0;">Clothing Business Management Assistant</p>
      </div>

      <div style="background-color: #f0fdf4; border: 1px solid #bbf7d0; border-radius: 12px; padding: 24px 16px; text-align: center; margin-bottom: 24px;">
        <p style="color: #166534; font-size: 14px; font-weight: 600; margin: 0 0 12px; text-transform: uppercase; letter-spacing: 0.5px;">Your Two-Factor Verification Code</p>
        <div style="font-size: 38px; font-weight: 800; letter-spacing: 10px; color: #14532d; font-family: 'Courier New', Courier, monospace; background: #ffffff; padding: 12px 24px; border-radius: 10px; display: inline-block; border: 2px dashed #86efac;">
          ${code}
        </div>
        <p style="color: #15803d; font-size: 12px; margin: 12px 0 0;">This code is valid for 10 minutes.</p>
      </div>

      <p style="color: #374151; font-size: 14px; line-height: 1.6; margin-bottom: 16px;">
        Hello <strong>${userName || 'User'}</strong>,<br/>
        A sign-in request was made for your Threadly account (${toEmail}). Please enter this code on the verification screen to proceed.
      </p>

      <p style="color: #9ca3af; font-size: 12px; line-height: 1.5; border-top: 1px solid #f3f4f6; padding-top: 16px; margin: 0;">
        If you did not attempt to log in, someone may know your password. Please sign in and update your security settings immediately.
      </p>
    </div>
  `;

  return deliverEmail({
    toEmail,
    subject: `Your Threadly Verification Code: ${code}`,
    text: `Your Threadly verification code is: ${code}. It expires in 10 minutes.`,
    html: htmlContent,
    code,
    logTag: '2FA Security',
    smtpFromLabel: 'Threadly Security',
  });
};

/**
 * Send Password Reset Code to user's email
 * @param {string} toEmail - Recipient email address
 * @param {string} code - 6-digit reset code
 * @param {string} userName - Optional user display name
 * @returns {Promise<{ sent: boolean, error?: string, simulated?: boolean }>}
 */
export const sendPasswordResetCode = async (toEmail, code, userName = '') => {
  const htmlContent = `
    <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; max-width: 520px; margin: 0 auto; padding: 32px 24px; background-color: #ffffff; border-radius: 16px; border: 1px solid #e5e7eb; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05);">
      <div style="text-align: center; margin-bottom: 28px;">
        <h1 style="color: #1e3a2f; font-size: 26px; font-weight: 800; letter-spacing: -0.5px; margin: 0;">Threadly</h1>
        <p style="color: #6b7280; font-size: 13px; margin: 4px 0 0;">Clothing Business Management Assistant</p>
      </div>

      <div style="background-color: #fef3c7; border: 1px solid #fde68a; border-radius: 12px; padding: 24px 16px; text-align: center; margin-bottom: 24px;">
        <p style="color: #92400e; font-size: 14px; font-weight: 600; margin: 0 0 12px; text-transform: uppercase; letter-spacing: 0.5px;">Password Reset Code</p>
        <div style="font-size: 38px; font-weight: 800; letter-spacing: 10px; color: #78350f; font-family: 'Courier New', Courier, monospace; background: #ffffff; padding: 12px 24px; border-radius: 10px; display: inline-block; border: 2px dashed #f59e0b;">
          ${code}
        </div>
        <p style="color: #b45309; font-size: 12px; margin: 12px 0 0;">This code will expire in 15 minutes.</p>
      </div>

      <p style="color: #374151; font-size: 14px; line-height: 1.6; margin-bottom: 16px;">
        Hello <strong>${userName || 'User'}</strong>,<br/>
        We received a request to reset the password for your Threadly account (${toEmail}). Enter the verification code above to create a new password.
      </p>

      <p style="color: #9ca3af; font-size: 12px; line-height: 1.5; border-top: 1px solid #f3f4f6; padding-top: 16px; margin: 0;">
        If you didn't request a password reset, you can safely ignore this email. Your current password remains unchanged.
      </p>
    </div>
  `;

  return deliverEmail({
    toEmail,
    subject: `Your Threadly Password Reset Code: ${code}`,
    text: `Your Threadly password reset code is: ${code}. It expires in 15 minutes.`,
    html: htmlContent,
    code,
    logTag: 'Password Reset',
    smtpFromLabel: 'Threadly Support',
  });
};
