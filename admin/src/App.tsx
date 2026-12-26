import { useState } from 'react';
import { AdminSectionId, Layout } from './components/Layout';
import { OverviewPage } from './pages/OverviewPage';

const SECTION_DESCRIPTIONS: Record<Exclude<AdminSectionId, 'overview'>, { title: string; stage: string; detail: string }> = {
  users: {
    title: 'User Management',
    stage: 'Stage 2 & Stage 8',
    detail: 'Search users, manage account status, RBAC roles, and deletion requests.',
  },
  foods: {
    title: 'Indian Food Database',
    stage: 'Stage 3 & Stage 8',
    detail: 'Manage ICMR-NIN/verified food records, regional translations (en/te/hi), and CSV imports.',
  },
  recipes: {
    title: 'Recipe Management',
    stage: 'Stage 3 & Stage 8',
    detail: 'Curate Indian recipes, verify ingredient grams, and publish/unpublish.',
  },
  exercises: {
    title: 'Exercise Library',
    stage: 'Stage 5 & Stage 8',
    detail: 'Manage wger/custom exercises, muscle subdivisions, alternatives, and safety notes.',
  },
  ai: {
    title: 'AI Coach Management',
    stage: 'Stage 6 & Stage 8',
    detail: 'Monitor Gemini free-tier quota usage, error logs, system prompts, and fallback templates.',
  },
  analytics: {
    title: 'Platform Analytics',
    stage: 'Stage 8',
    detail: 'Track verified feature usage, workout completion, retention, and application errors.',
  },
  content: {
    title: 'Educational Content',
    stage: 'Stage 8',
    detail: 'Manage nutrition guidance, fitness tips, and user announcements.',
  },
  settings: {
    title: 'System Settings',
    stage: 'Stage 8',
    detail: 'Configure feature flags, maintenance mode, and backend health checks.',
  },
};

export function App() {
  const [section, setSection] = useState<AdminSectionId>('overview');

  return (
    <Layout activeSection={section} onSelectSection={setSection}>
      {section === 'overview' ? (
        <OverviewPage />
      ) : (
        <div className="rounded-xl border border-slate-800 bg-slate-900/70 p-6 max-w-2xl">
          <span className="inline-block rounded-full bg-emerald-500/15 px-3 py-1 text-xs font-medium text-emerald-300">
            Scheduled for {SECTION_DESCRIPTIONS[section].stage}
          </span>
          <h2 className="mt-3 text-xl font-semibold">{SECTION_DESCRIPTIONS[section].title}</h2>
          <p className="mt-2 text-sm text-slate-400">{SECTION_DESCRIPTIONS[section].detail}</p>
        </div>
      )}
    </Layout>
  );
}

export default App;
