export const ML_REQUEST_TIMEOUT_MS = 20000;

const isLoopbackUrl = (url = '') =>
  /^https?:\/\/(127\.0\.0\.1|localhost|\[::1\])(?::\d+)?(\/|$)/i.test(url);

const isLoopbackMongoUri = (uri = '') =>
  /^mongodb(\+srv)?:\/\/(?:[^@]+@)?(127\.0\.0\.1|localhost|\[::1\])(?:[:/,]|$)/i.test(uri);

export function getMlBaseUrl() {
  return (process.env.ML_SERVICE_URL || 'http://127.0.0.1:8000').replace(/\/+$/, '');
}

/**
 * Build payload for Python ML calls, preventing a local MongoMemoryServer URI
 * (127.0.0.1/localhost) from being forwarded to a remote ML service.
 */
export function buildMlPayload(payload, mlUrl = getMlBaseUrl()) {
  const mongoUri = process.env.MONGO_URI;
  if (process.env.NODE_ENV === 'production' || !mongoUri) {
    return payload;
  }
  if (isLoopbackMongoUri(mongoUri) && !isLoopbackUrl(mlUrl)) {
    return payload;
  }
  return { ...payload, mongoUri };
}
