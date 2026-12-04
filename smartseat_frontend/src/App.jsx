import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { ThemeProvider } from './contexts/ThemeContext';
import { AuthProvider } from './contexts/AuthContext';
import { Toaster } from './components/ui/sonner';
import { ProtectedRoute } from './components/ProtectedRoute';
import { AppLayout } from './components/layout/AppLayout';
import { LoginPage } from './pages/LoginPage';
import AccessDeniedPage from './pages/AccessDeniedPage';
import OperatorDashboardPage from './pages/OperatorDashboardPage';
import  SeatManagementPage  from './pages/SeatManagementPage';
// import { FaultsLogsPage } from './pages/FaultsLogsPage';
// import { VehicleManagementPage } from './pages/VehicleManagementPage';
import { UserManagementPage } from './pages/UserManagementPage';
import  MainDashboardPage  from './pages/Dashboard/Dashboard';
// import { AnalyticsPage } from './pages/AnalyticsPage';

export default function App() {
  return (
    <BrowserRouter>
      <ThemeProvider>
        <AuthProvider>
          <Routes>
            {/* Public routes */}
            <Route path="/login" element={<LoginPage />} />
            <Route path="/access-denied" element={<AccessDeniedPage />} />
            
            {/* Protected routes */}
            <Route element={<ProtectedRoute><AppLayout /></ProtectedRoute>}>
                   <Route path="/dashboard" element={<MainDashboardPage />} />
              <Route path="/operatordashboard" element={<OperatorDashboardPage />} />
              <Route path="/seat-management" element={<SeatManagementPage />} />
              {/* <Route path="/faults-logs" element={<FaultsLogsPage />} /> */}
              {/* <Route path="/vehicles" element={<VehicleManagementPage />} /> */}
              <Route path="/users" element={<UserManagementPage />} />
              {/* <Route path="/analytics" element={<AnalyticsPage />} /> */}
            </Route>

            {/* Catch-all route - redirect unknown paths to dashboard if authenticated */}
            <Route path="*" element={
              <ProtectedRoute>
                <Navigate to="/dashboard" replace />
              </ProtectedRoute>
            } />
          </Routes>
          <Toaster />
        </AuthProvider>
      </ThemeProvider>
    </BrowserRouter>
  );
}
