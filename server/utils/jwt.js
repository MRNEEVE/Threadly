/**
 * Resolve JWT signing/verification secret.
 * Requires JWT_SECRET in production; uses a dev-only fallback in non-production.
 */
export function getJwtSecret() {
  if (process.env.JWT_SECRET) {
    return process.env.JWT_SECRET;
  }
  if (process.env.NODE_ENV === 'production') {
    throw new Error('JWT_SECRET environment variable is required in production.');
  }
  return 'threadly-dev-jwt-secret';
}
