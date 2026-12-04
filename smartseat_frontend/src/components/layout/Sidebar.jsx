import { NavLink, useNavigate } from 'react-router-dom';
import {
  LayoutDashboard,
  Armchair,
  Users,
  LogOut,
} from 'lucide-react';
import { useAuth } from '../../contexts/AuthContext';
import { cn } from '../ui/utils';

const navItems = [
  { to: '/dashboard', icon: LayoutDashboard, label: 'Dashboard' },
  { to: '/users', icon: Users, label: 'Users', adminOnly: true },
  { to: '/seat-management', icon: Armchair, label: 'Seat Management' },
  { to: '/operatordashboard', icon: Users, label: 'Operators', adminOnly: true },
];

export function Sidebar() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();

  const handleSignOut = async () => {
    try {
      await logout(); // Uses context's logout which handles both API call + state cleanup
    } finally {
      navigate('/login');
    }
  };

  const filteredNavItems = navItems.filter(
    (item) => !item.adminOnly || user?.role === 'admin'
  );

  return (
    <div className="w-56 border-r bg-card h-[calc(100vh-3.5rem)] sticky top-14 flex flex-col justify-between">
      {/* Top Navigation */}
      <nav className="p-4 space-y-1">
        {filteredNavItems.map((item) => (
          <NavLink
            key={item.to}
            to={item.to}
            className={({ isActive }) =>
              cn(
                'flex items-center gap-3 px-3 py-2 rounded-md transition-colors text-sm',
                isActive
                  ? 'bg-primary-50 dark:bg-primary-950 text-primary-700 dark:text-primary-400'
                  : 'text-muted-foreground hover:bg-accent hover:text-foreground'
              )
            }
          >
            {() => (
              <>
                <item.icon className="h-4 w-4" />
                <span>{item.label}</span>
              </>
            )}
          </NavLink>
        ))}
      </nav>

      {/* Sign Out Button */}
      <div className="p-4 border-t">
        <button
          onClick={handleSignOut}
          className="w-full flex items-center gap-3 px-3 py-2 rounded-md text-sm text-red-600 hover:bg-red-100 dark:hover:bg-red-900 hover:text-red-700 transition-colors"
        >
          <LogOut className="h-4 w-4" />
          <span>Sign Out</span>
        </button>
      </div>
    </div>
  );
}
