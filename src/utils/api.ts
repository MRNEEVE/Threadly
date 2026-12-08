// Helper function to get auth headers for API calls
export function getAuthHeaders(): Record<string, string> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  };

  try {
    const stored = localStorage.getItem('threadly_user');
    if (stored) {
      const user = JSON.parse(stored);
      if (user?.token) {
        headers['Authorization'] = `Bearer ${user.token}`;
      }
    }
  } catch {
    // ignore parse errors
  }

  return headers;
}

// Helper for fetch with auth (retries transient 502/503 on GET while backend restarts)
export async function authFetch(url: string, options: RequestInit = {}): Promise<Response> {
  const method = (options.method || 'GET').toUpperCase();
  const canRetry = method === 'GET' || method === 'HEAD';
  const maxAttempts = canRetry ? 4 : 1;

  let response: Response | undefined;
  let lastError: unknown;

  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    const headers = getAuthHeaders();
    try {
      response = await fetch(url, {
        ...options,
        headers: {
          ...headers,
          ...(options.headers || {}),
        },
      });

      if (!canRetry || (response.status !== 502 && response.status !== 503) || attempt === maxAttempts) {
        break;
      }
    } catch (err) {
      lastError = err;
      if (!canRetry || attempt === maxAttempts) {
        throw err;
      }
    }

    await new Promise((resolve) => setTimeout(resolve, 600));
  }

  if (!response) {
    throw lastError ?? new Error('Network request failed');
  }

  if (response.status === 401) {
    console.warn(`[authFetch] 401 Unauthorized encountered on ${url}`);
    // If unauthorized, broadcast custom event so UI can react if needed
    window.dispatchEvent(new CustomEvent('auth:unauthorized', { detail: { url } }));
  }

  return response;
}
