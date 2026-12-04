import React, { useState, useEffect } from 'react';
import { Moon, Sun, Bell, User, X, RollerCoaster } from 'lucide-react';
import { useTheme } from '../../contexts/ThemeContext';
import { useAuth } from '../../contexts/AuthContext';
import { Button } from '../ui/button';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
} from '../ui/dialog';
import Operatorservice from '../../services/operatorservice';

export function Topbar() {
  const { theme, toggleTheme } = useTheme();
  const { user } = useAuth();
  const [profileOpen, setProfileOpen] = useState(false);
  const [userDetails, setUserDetails] = useState(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (profileOpen && user?.id) {
      fetchUserDetails();
    }
  }, [profileOpen, user?.id]);

  const fetchUserDetails = async () => {
    setLoading(true);
    try {
      const identifier = user.id || sessionStorage.getItem('UserId');
      const details = await Operatorservice.getUserById(identifier);
      setUserDetails(details);
    } catch {
      if (user?.email) {
        setUserDetails({
          username: user?.username || sessionStorage.getItem('UserId'),
          email: user?.email,
          name: sessionStorage.getItem('UserId'),
          role: user?.role,
        });
      }
    } finally {
      setLoading(false);
    }
  };

  const username = user?.username || sessionStorage.getItem('UserId') || 'User';
  const role = user?.role || sessionStorage.getItem('Role') || 'User';

  return (
    <>
      <div className="h-14 border-b bg-card flex items-center justify-between px-6 sticky top-0 z-40">
        <div className="flex items-center gap-3">
          <div className="h-8 w-8 rounded-lg bg-primary-600 flex items-center justify-center">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
              <path d="M4 9V6C4 4.89543 4.89543 4 6 4H18C19.1046 4 20 4.89543 20 6V9M4 9H20M4 9V18C4 19.1046 4.89543 20 6 20H18C19.1046 20 20 19.1046 20 18V9M8 12H16" stroke="white" strokeWidth="2" strokeLinecap="round"/>
            </svg>
          </div>
          <h1 className="text-sm font-normal text-foreground">SmartSeat</h1>
        </div>

        <div className="flex items-center gap-1">
          <Button
            variant="ghost"
            size="icon"
            onClick={toggleTheme}
            className="hover:bg-accent"
          >
            {theme === 'light' ? (
              <Moon className="h-4 w-4" />
            ) : (
              <Sun className="h-4 w-4" />
            )}
          </Button>

          {/* <Button variant="ghost" size="icon" className="relative hover:bg-accent">
            <Bell className="h-4 w-4" />
            <span className="absolute top-1.5 right-1.5 h-2 w-2 rounded-full bg-primary-600" />
          </Button> */}

          <div className="h-6 w-px bg-border mx-2" />

        <Button
  variant="ghost"
  className="flex items-center gap-2 hover:bg-accent px-3 py-1.5"
  onClick={() => setProfileOpen(true)}
>
  <div className="h-7 w-7 rounded-full bg-primary-100 dark:bg-primary-900 flex items-center justify-center">
    <span className="text-xs font-medium text-primary-700 dark:text-primary-400">
      {username.slice(0, 2).toUpperCase()}
    </span>
  </div>
  <div className="text-left hidden md:block">
    <div className="text-sm font-medium leading-tight">{username}</div>
    <div className="text-xs text-muted-foreground leading-tight" style={{ textTransform: 'uppercase' }}>{role}</div>
  </div>
</Button>
        </div>
      </div>

      {/* Profile Dialog (uses Dialog component instead of raw divs)
      <Dialog open={profileOpen} onOpenChange={setProfileOpen}>
        <DialogContent className="max-w-sm">
          <DialogHeader>
            <DialogTitle>User Profile</DialogTitle>
          </DialogHeader>

          {loading ? (
            <div className="flex items-center justify-center py-12">
              <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary-600" />
            </div>
          ) : userDetails ? (
            <div className="space-y-4">
              <div className="flex items-center gap-3">
                <div className="h-12 w-12 rounded-full bg-primary-100 dark:bg-primary-900 flex items-center justify-center">
                  <User className="h-6 w-6 text-primary-700 dark:text-primary-400" />
                 
                </div>
                <div>
                  <h3 className="font-semibold">{userDetails.name || username}</h3>
                  <p className="text-xs text-muted-foreground">{userDetails.email}</p>
                </div>
              </div>
            </div>
          ) : (
            <div className="text-center py-12 text-muted-foreground text-sm">
              No user details available
            </div>
          )}
        </DialogContent>
      </Dialog> */}
    </>
  );
}