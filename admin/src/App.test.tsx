import { render, screen, waitFor } from '@testing-library/react';
import { vi } from 'vitest';
import App from './App';

describe('FitLife AI Admin Portal', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('renders overview and live backend health status when API responds', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockImplementation((input) => {
      const url = String(input);
      if (url.endsWith('/health')) {
        return Promise.resolve(
          new Response(
            JSON.stringify({
              status: 'ok',
              app_name: 'FitLife AI API',
              version: '0.1.0',
              environment: 'test',
            }),
            { status: 200 }
          )
        );
      }
      if (url.endsWith('/api/v1/health/db')) {
        return Promise.resolve(
          new Response(
            JSON.stringify({
              status: 'ok',
              database_backend: 'sqlite',
              connected: true,
              feature_flags_count: 0,
            }),
            { status: 200 }
          )
        );
      }
      return Promise.resolve(
        new Response(
          JSON.stringify({
            current_stage: 1,
            ai_configured: false,
            modules: [
              { stage: 1, name: 'Architecture & Foundation', status: 'active', completion_percent: 100 },
            ],
          }),
          { status: 200 }
        )
      );
    });

    render(<App />);

    expect(screen.getByText('System Foundation Overview')).toBeInTheDocument();

    await waitFor(() => {
      expect(screen.getByText(/OK \(0\.1\.0\)/i)).toBeInTheDocument();
      expect(screen.getByText('Connected')).toBeInTheDocument();
    });

    expect(fetchMock).toHaveBeenCalledTimes(3);
  });
});
