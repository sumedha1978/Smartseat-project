export default function authHeader() {
    const accessToken = sessionStorage.getItem('token');
    const isLoggedIn = sessionStorage.getItem('isLoggedIn') === 'true';
  
    if (accessToken && isLoggedIn) {
      return { Authorization: 'Bearer ' + accessToken };
    } else {
      // If we have a token but isLoggedIn is false, clean up the session
      if (accessToken) {
        sessionStorage.clear();
      }
      return {};
    }
  }