import { useEffect, useState } from 'react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { CheckCircle2, AlertTriangle, RefreshCw, Server, Database as DbIcon, Sparkles } from 'lucide-react';
import {
  adminApi,
  DatabaseHealthResponse,
  HealthResponse,
  SystemModulesResponse,
} from '../api/client';

export function OverviewPage() {
  const [health, setHealth] = useState<HealthResponse | null>(null);
  const [dbHealth, setDbHealth] = useState<DatabaseHealthResponse | null>(null);
  const [modules, setModules] = useState<SystemModulesResponse | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState<boolean>(true);

  const loadStatus = async () => {
    setLoading(true);
    setError(null);
    try {
      const [h, db, mod] = await Promise.all([
        adminApi.getHealth(),
        adminApi.getDatabaseHealth(),
        adminApi.getSystemModules(),
      ]);
      setHealth(h);
      setDbHealth(db);
      setModules(mod);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to reach FitLife AI backend');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadStatus();
  }, []);

  return (
    <div className="space-y-6">
      <header className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h2 className="text-2xl font-semibold tracking-tight">System Foundation Overview</h2>
          <p className="text-sm text-slate-400">
            Live backend connectivity, database readiness, and 10-stage build progress ({adminApi.getBaseUrl()})
          </p>
        </div>
        <button
          type="button"
          onClick={() => void loadStatus()}
          className="inline-flex items-center gap-2 rounded-lg border border-slate-700 bg-slate-900 px-3.5 py-2 text-sm font-medium hover:bg-slate-800"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          Refresh Status
        </button>
      </header>

      {error && (
        <div
          role="alert"
          className="flex items-start gap-3 rounded-xl border border-amber-500/30 bg-amber-500/10 p-4 text-sm text-amber-200"
        >
          <AlertTriangle className="h-5 w-5 shrink-0 text-amber-400" />
          <div>
            <p className="font-medium">Backend API unreachable</p>
            <p className="text-amber-300/90">
              {error}. Start FastAPI locally with <code className="font-mono">uvicorn app.main:app --port 8000</code>.
            </p>
          </div>
        </div>
      )}

      <section className="grid grid-cols-1 gap-4 md:grid-cols-3">
        <div className="rounded-xl border border-slate-800 bg-slate-900/70 p-5">
          <div className="flex items-center justify-between text-slate-400 text-sm">
            <span>Backend API</span>
            <Server className="h-4 w-4 text-emerald-400" />
          </div>
          <p className="mt-3 text-xl font-semibold flex items-center gap-2">
            {health ? (
              <>
                <CheckCircle2 className="h-5 w-5 text-emerald-400" />
                {health.status.toUpperCase()} ({health.version})
              </>
            ) : (
              <span>{loading ? 'Checking...' : 'Offline'}</span>
            )}
          </p>
          <p className="mt-1 text-xs text-slate-400">
            Env: {health?.environment ?? 'unknown'}
          </p>
        </div>

        <div className="rounded-xl border border-slate-800 bg-slate-900/70 p-5">
          <div className="flex items-center justify-between text-slate-400 text-sm">
            <span>Database Connectivity</span>
            <DbIcon className="h-4 w-4 text-sky-400" />
          </div>
          <p className="mt-3 text-xl font-semibold">
            {dbHealth ? (dbHealth.connected ? 'Connected' : 'Disconnected') : loading ? 'Checking...' : 'Unavailable'}
          </p>
          <p className="mt-1 text-xs text-slate-400">
            Engine: {dbHealth?.database_backend ?? 'n/a'} • Feature flags: {dbHealth?.feature_flags_count ?? 0}
          </p>
        </div>

        <div className="rounded-xl border border-slate-800 bg-slate-900/70 p-5">
          <div className="flex items-center justify-between text-slate-400 text-sm">
            <span>Gemini AI Config</span>
            <Sparkles className="h-4 w-4 text-violet-400" />
          </div>
          <p className="mt-3 text-xl font-semibold">
            {modules ? (modules.ai_configured ? 'Key Configured' : 'Deterministic Fallback') : loading ? 'Checking...' : 'Unknown'}
          </p>
          <p className="mt-1 text-xs text-slate-400">
            Active Stage: {modules?.current_stage ?? 1} / 10
          </p>
        </div>
      </section>

      <section className="rounded-xl border border-slate-800 bg-slate-900/70 p-5">
        <h3 className="text-base font-medium mb-1">10-Stage Implementation Readiness</h3>
        <p className="text-xs text-slate-400 mb-4">
          Live status reported by <code className="font-mono">/api/v1/system/modules</code> (no fabricated usage metrics)
        </p>

        {modules && modules.modules.length > 0 ? (
          <div className="h-72 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={modules.modules} margin={{ top: 10, right: 16, left: 0, bottom: 20 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis
                  dataKey="stage"
                  tickFormatter={(v) => `S${v}`}
                  stroke="#94a3b8"
                  fontSize={12}
                />
                <YAxis domain={[0, 100]} stroke="#94a3b8" fontSize={12} unit="%" />
                <Tooltip
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#334155', color: '#f8fafc' }}
                  formatter={(value: number) => [`${value}%`, 'Completion']}
                />
                <Bar dataKey="completion_percent" fill="#10b981" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        ) : (
          <p className="text-sm text-slate-400">
            {loading ? 'Loading roadmap modules...' : 'Connect to the backend API to view live stage readiness.'}
          </p>
        )}
      </section>
    </div>
  );
}
