'use client';

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';

export type HangarTheme = 'dark' | 'light';

interface AppUIContextValue {
  theme: HangarTheme;
  toggleTheme: () => void;
  isDownloadOpen: boolean;
  openDownloadModal: () => void;
  closeDownloadModal: () => void;
}

const AppUIContext = createContext<AppUIContextValue | null>(null);

export function AppUIProvider({ children }: { children: React.ReactNode }) {
  const [theme, setTheme] = useState<HangarTheme>('dark');
  const [isDownloadOpen, setIsDownloadOpen] = useState(false);

  useEffect(() => {
    try {
      const saved = window.localStorage.getItem('stamp-hangar-theme');
      const resolved: HangarTheme = saved === 'light' ? 'light' : 'dark';
      setTheme(resolved);
      document.documentElement.classList.toggle('dark', resolved === 'dark');
      document.documentElement.classList.toggle('light', resolved === 'light');
    } catch {
      document.documentElement.classList.add('dark');
    }
  }, []);

  const toggleTheme = useCallback(() => {
    setTheme((prev) => {
      const next: HangarTheme = prev === 'dark' ? 'light' : 'dark';
      try {
        window.localStorage.setItem('stamp-hangar-theme', next);
      } catch {
        // Ignore storage restrictions
      }
      document.documentElement.classList.toggle('dark', next === 'dark');
      document.documentElement.classList.toggle('light', next === 'light');
      return next;
    });
  }, []);

  const openDownloadModal = useCallback(() => setIsDownloadOpen(true), []);
  const closeDownloadModal = useCallback(() => setIsDownloadOpen(false), []);

  const value = useMemo(
    () => ({
      theme,
      toggleTheme,
      isDownloadOpen,
      openDownloadModal,
      closeDownloadModal,
    }),
    [theme, toggleTheme, isDownloadOpen, openDownloadModal, closeDownloadModal],
  );

  return (
    <AppUIContext.Provider value={value}>{children}</AppUIContext.Provider>
  );
}

export function useAppUI(): AppUIContextValue {
  const ctx = useContext(AppUIContext);
  if (!ctx) {
    throw new Error('useAppUI must be used inside AppUIProvider');
  }
  return ctx;
}
