import { ReactNode } from 'react';
import {
  Activity,
  Bot,
  Database,
  Dumbbell,
  FileText,
  LayoutDashboard,
  Settings,
  Users,
  UtensilsCrossed,
} from 'lucide-react';

export type AdminSectionId =
  | 'overview'
  | 'users'
  | 'foods'
  | 'recipes'
  | 'exercises'
  | 'ai'
  | 'analytics'
  | 'content'
  | 'settings';

interface NavItem {
  id: AdminSectionId;
  label: string;
  stage: string;
  icon: ReactNode;
}

const NAV_ITEMS: NavItem[] = [
  { id: 'overview', label: 'Overview', stage: 'Stage 1', icon: <LayoutDashboard className="h-4 w-4" /> },
  { id: 'users', label: 'Users', stage: 'Stage 8', icon: <Users className="h-4 w-4" /> },
  { id: 'foods', label: 'Food Database', stage: 'Stage 8', icon: <Database className="h-4 w-4" /> },
  { id: 'recipes', label: 'Recipes', stage: 'Stage 8', icon: <UtensilsCrossed className="h-4 w-4" /> },
  { id: 'exercises', label: 'Exercises', stage: 'Stage 8', icon: <Dumbbell className="h-4 w-4" /> },
  { id: 'ai', label: 'AI Management', stage: 'Stage 8', icon: <Bot className="h-4 w-4" /> },
  { id: 'analytics', label: 'Analytics', stage: 'Stage 8', icon: <Activity className="h-4 w-4" /> },
  { id: 'content', label: 'Content', stage: 'Stage 8', icon: <FileText className="h-4 w-4" /> },
  { id: 'settings', label: 'System Settings', stage: 'Stage 8', icon: <Settings className="h-4 w-4" /> },
];

interface LayoutProps {
  activeSection: AdminSectionId;
  onSelectSection: (section: AdminSectionId) => void;
  children: ReactNode;
}

export function Layout({ activeSection, onSelectSection, children }: LayoutProps) {
  return (
    <div className="min-h-screen bg-slate-950 text-slate-100 flex">
      <aside className="w-64 border-r border-slate-800 bg-slate-900/70 p-4 flex flex-col">
        <div className="mb-6 px-2">
          <div className="flex items-center gap-2">
            <span className="inline-flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-500/20 text-emerald-400 font-bold">
              F
            </span>
            <div>
              <h1 className="text-base font-semibold tracking-tight">FitLife AI</h1>
              <p className="text-xs text-slate-400">Admin Console</p>
            </div>
          </div>
        </div>

        <nav className="space-y-1 flex-1" aria-label="Admin Navigation">
          {NAV_ITEMS.map((item) => {
            const isActive = activeSection === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => onSelectSection(item.id)}
                className={`w-full flex items-center justify-between rounded-lg px-3 py-2 text-sm transition ${
                  isActive
                    ? 'bg-emerald-500/15 text-emerald-300 font-medium'
                    : 'text-slate-300 hover:bg-slate-800/80'
                }`}
              >
                <span className="flex items-center gap-2.5">
                  {item.icon}
                  {item.label}
                </span>
                <span className="text-[11px] text-slate-500">{item.stage}</span>
              </button>
            );
          })}
        </nav>

        <div className="mt-4 rounded-lg border border-slate-800 bg-slate-900 p-3 text-xs text-slate-400">
          Zero-cost architecture • Stage 1 Foundation
        </div>
      </aside>

      <main className="flex-1 p-6 md:p-8 overflow-y-auto">{children}</main>
    </div>
  );
}
