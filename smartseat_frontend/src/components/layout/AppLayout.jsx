import { Outlet, useNavigate } from 'react-router-dom';
import { useState, useEffect } from 'react';
import { Topbar } from './Topbar';
import { Sidebar } from './Sidebar';
import { useAuth } from '../../contexts/AuthContext';
import {
  CommandDialog,
  CommandInput,
  CommandList,
  CommandEmpty,
  CommandGroup,
  CommandItem,
  CommandShortcut,
} from '../ui/command';

export function AppLayout() {
  const [open, setOpen] = useState(false);
  
  const navigate = useNavigate();
  const { logout } = useAuth();

  const commands = [
    { id: 'dashboard', label: 'Dashboard', href: '/dashboard' },
    { id: 'users', label: 'Users', href: '/users' },
    { id: 'seat-management', label: 'Seat Management', href: '/seat-management' },
    { id: 'faults-logs', label: 'Faults & Logs', href: '/faults-logs' },
    // { id: 'vehicles', label: 'Vehicles', href: '/vehicles' },
    // { id: 'users', label: 'Users', href: '/users' },
    // { id: 'analytics', label: 'Analytics', href: '/analytics' },
    { id: 'logout', label: 'Logout', action: () => logout() },
  ];

  useEffect(() => {
    function onKey(e) {
      // Toggle with Ctrl/Cmd + K
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setOpen((v) => !v);
      }
    }

    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  function handleSelect(cmd) {
    setOpen(false);
    if (cmd.href) {
      navigate(cmd.href);
    } else if (cmd.action) {
      cmd.action();
    }
  }

  return (
    <div className="min-h-screen bg-background">
      <Topbar onCommandOpen={() => setOpen(true)} />
      <div className="flex">
        <Sidebar />
        <main className="flex-1 p-8">
          <Outlet />
        </main>
      </div>

      <CommandDialog open={open} onOpenChange={setOpen} title="Go to...">
        <CommandInput placeholder="Type a page or action..." />
        <CommandList>
          <CommandEmpty>No results.</CommandEmpty>

          <CommandGroup>
            {commands.map((c) => (
              <CommandItem
                key={c.id}
                onSelect={() => handleSelect(c)}
              >
                {c.label}
                <CommandShortcut>{c.href ?? ''}</CommandShortcut>
              </CommandItem>
            ))}
          </CommandGroup>
        </CommandList>
      </CommandDialog>
    </div>
  );
}
