export interface HealthResponse {
  status: string;
  app_name: string;
  version: string;
  environment: string;
}

export interface DatabaseHealthResponse {
  status: string;
  database_backend: string;
  connected: boolean;
  feature_flags_count: number;
}

export interface ModuleStatusItem {
  stage: number;
  name: string;
  status: string;
  completion_percent: number;
}

export interface SystemModulesResponse {
  current_stage: number;
  ai_configured: boolean;
  modules: ModuleStatusItem[];
}

const API_BASE_URL =
  import.meta.env.VITE_API_BASE_URL?.replace(/\/$/, '') || 'http://localhost:8000';

async function fetchJson<T>(path: string): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, {
    headers: { Accept: 'application/json' },
  });
  if (!response.ok) {
    throw new Error(`HTTP ${response.status} from ${path}`);
  }
  return (await response.json()) as T;
}

export const adminApi = {
  getBaseUrl: () => API_BASE_URL,
  getHealth: () => fetchJson<HealthResponse>('/health'),
  getDatabaseHealth: () => fetchJson<DatabaseHealthResponse>('/api/v1/health/db'),
  getSystemModules: () => fetchJson<SystemModulesResponse>('/api/v1/system/modules'),
};
