export const PAKISTANI_PHONE_ERROR_MESSAGE =
  'Please enter a valid Pakistani mobile number (e.g., +92 300 1234567 or 03001234567).';

const SEQUENTIAL_NINE_DIGITS = new Set([
  '123456789',
  '012345678',
  '987654321',
  '876543210',
]);

export function normalizePakistaniPhoneInput(value) {
  return String(value ?? '').trim().replace(/[\s()-]/g, '');
}

/**
 * Validates optional Pakistani mobile numbers in local (03XXXXXXXXX) or
 * international (+923XXXXXXXXX) format, rejecting short/long, invalid prefix,
 * repeated-digit, and full-sequential fake numbers.
 */
export function isValidPakistaniPhone(value) {
  const trimmed = String(value ?? '').trim();
  if (!trimmed) {
    return true;
  }

  const stripped = normalizePakistaniPhoneInput(trimmed);
  if (!/^(03\d{9}|\+923\d{9})$/.test(stripped)) {
    return false;
  }

  const after03 = stripped.startsWith('+92') ? stripped.slice(4) : stripped.slice(2);
  const subscriberDigits = after03.slice(2);

  if (/^(\d)\1{6}$/.test(subscriberDigits)) {
    return false;
  }

  if (/^(\d)\1{8}$/.test(after03) || SEQUENTIAL_NINE_DIGITS.has(after03)) {
    return false;
  }

  return true;
}

export function validateOptionalPakistaniPhone(value) {
  return isValidPakistaniPhone(value) ? null : PAKISTANI_PHONE_ERROR_MESSAGE;
}
