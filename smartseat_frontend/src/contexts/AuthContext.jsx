import React, { createContext, useContext, useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import authService from '../services/authService';

const AuthContext = createContext(undefined);

// ── Session storage keys ──
const SESSION_KEYS = ['token', 'isLoggedIn', 'Role', 'UserId', 'Email', 'expiryTime'];

// ── Normalize role to lowercase string ──
function normalizeRole(raw) {
  if (!raw) return null;
  try {
    if (raw.startsWith?.('[') || raw.startsWith?.('{')) {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) {
        const found = parsed.find(r => String(r).toLowerCase().includes('admin'));
        return found ? 'admin' : String(parsed[0] || '').toLowerCase() || null;
      }
      if (parsed.role) return String(parsed.role).toLowerCase();
      return null;
    }
  } catch {
    // fallthrough
  }
  if (raw.includes?.(',') || raw.includes?.(' ')) {
    const parts = raw.split(/[,\s]+/).map(p => p.trim().toLowerCase()).filter(Boolean);
    return parts.find(p => p.includes('admin')) || parts[0] || null;
  }
  return String(raw).toLowerCase();
}

// ── Build user object from session storage ──
function buildUserFromSession(fallbackEmail) {
  const role = sessionStorage.getItem('Role');
  const userId = sessionStorage.getItem('UserId');
  const email = sessionStorage.getItem('Email');

  if (!role && !userId) return null;

  return {
    id: userId || null,
    role: normalizeRole(role),
    email: email || fallbackEmail || null,
  };
}

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const navigate = useNavigate();

  // ── Single session check (consolidates the two overlapping useEffects) ──
  const checkSession = useCallback(() => {
    const token = sessionStorage.getItem('token');
    const isLoggedIn = sessionStorage.getItem('isLoggedIn') === 'true';

    if (isLoggedIn) {
      setUser(buildUserFromSession());
    } else {
      // Clear partial session data
      SESSION_KEYS.forEach(k => sessionStorage.removeItem(k));
      setUser(null);
    }
  }, []);

  // Initialize on mount
  useEffect(() => {
    checkSession();
    setIsLoading(false);

    // Sync across tabs via storage event
    const handleStorage = (e) => {
      if (SESSION_KEYS.includes(e.key)) checkSession();
    };
    window.addEventListener('storage', handleStorage);
    return () => window.removeEventListener('storage', handleStorage);
  }, [checkSession]);

  // ── Session expiry check (every 30s instead of 5s) ──
  useEffect(() => {
    const checkExpiry = () => {
      const expiryTime = Number(sessionStorage.getItem('expiryTime'));
      if (expiryTime && Date.now() >= expiryTime) {
        sessionStorage.clear();
        setUser(null);
        navigate('/login', { replace: true });
      }
    };

    checkExpiry();
    const interval = setInterval(checkExpiry, 30000);
    return () => clearInterval(interval);
  }, [navigate]);

  const login = async (username, password) => {
    const response = await authService.login(username, password);
    const storedUser = buildUserFromSession(username);
    if (storedUser) {
      setUser(storedUser);
    }
    setIsLoading(false);
    return response;
  };

  const logout = async () => {
    try {
      await authService.logout();
    } catch {
      // authService.logout already clears session in its finally block
    }
    setUser(null);
  };

  return (
    <AuthContext.Provider value={{
      user,
      login,
      logout,
      isAuthenticated: !!user,
      isLoading,
    }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within AuthProvider');
  }
  return context;
}
