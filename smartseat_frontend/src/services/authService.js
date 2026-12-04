import apiClient from "./apiClient";

// Lightweight JWT payload decoder (no signature verification).
function decodeJwt(token) {
  try {
    const parts = token.split(".");
    if (parts.length < 2) return null;
    const payload = parts[1];
    const base64 = payload.replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(
      base64.length + ((4 - (base64.length % 4)) % 4),
      "="
    );
    const json = decodeURIComponent(
      atob(padded)
        .split("")
        .map((c) => "%" + ("00" + c.charCodeAt(0).toString(16)).slice(-2))
        .join("")
    );
    return JSON.parse(json);
  } catch {
    return null;
  }
}

class AuthService {
  // ── LOGIN ──
  async login(username, password) {
    const response = await apiClient.post(
      "auth/login",
      { username, password },
      { headers: { "Content-Type": "application/json" } }
    );

    // The backend may send the token under several keys
    const token =
      response.data &&
      (response.data.JWT_token ||
        response.data.token ||
        response.data.jwt ||
        response.data.JWT ||
        response.data.accessToken ||
        response.data.access_token);

    if (token) {
      const decoded = decodeJwt(token);
      const userId = decoded?.userId || decoded?.sub || null;
      const role = decoded?.role || decoded?.roles || decoded?.roleName || "USER";
      const email = decoded?.email || decoded?.preferred_username || username;

      // Set expiry from JWT exp if available, otherwise default 30 minutes
      const now = Date.now();
      const expiryFromToken = decoded?.exp ? decoded.exp * 1000 : null;
      const expiryTime =
        expiryFromToken && expiryFromToken > now
          ? expiryFromToken
          : now + 30 * 60 * 1000;

      sessionStorage.setItem("token", token);
      sessionStorage.setItem("isLoggedIn", "true");
      sessionStorage.setItem("Role", role);
      sessionStorage.setItem("UserId", userId);
      sessionStorage.setItem("Email", email);
      sessionStorage.setItem("expiryTime", expiryTime.toString());
    } else if (response.data) {
      // Handle responses that return user info directly (no JWT)
      const maybeUser = response.data.user || response.data;
      const userId = maybeUser.userId || maybeUser.id || maybeUser.UserId || null;
      const role = maybeUser.role || maybeUser.Role || maybeUser.roles || "USER";
      const email = maybeUser.email || maybeUser.Email || username;
      const fallbackExpiry = Date.now() + 30 * 60 * 1000;

      sessionStorage.setItem("token", token || "");
      if (userId) sessionStorage.setItem("UserId", userId);
      sessionStorage.setItem("Role", role);
      sessionStorage.setItem("Email", email);
      sessionStorage.setItem("isLoggedIn", "true");
      sessionStorage.setItem("expiryTime", fallbackExpiry.toString());
    } else {
      // Fallback if the backend returns success but no body
      const fallbackExpiry = Date.now() + 30 * 60 * 1000;
      sessionStorage.setItem("token", "");
      sessionStorage.setItem("Role", "USER");
      sessionStorage.setItem("Email", username);
      sessionStorage.setItem("isLoggedIn", "true");
      sessionStorage.setItem("expiryTime", fallbackExpiry.toString());
    }

    return response;
  }

  // ── REGISTER ──
  async register(userData) {
    const response = await apiClient.post("auth/register", userData);
    return response;
  }

  // ── FORGET PASSWORD ──
  async forgetPassword(email, password) {
    const params = new URLSearchParams({ email, password });
    const response = await apiClient.post(
      `auth/forgetPassword?${params.toString()}`
    );
    return response;
  }

  // ── LOGOUT ──
  async logout() {
    const token = sessionStorage.getItem("token");

    try {
      await apiClient.post(
        "auth/logout",
        {},
        { headers: { Authorization: `Bearer ${token}` } }
      );
    } finally {
      // Always clear storage even if API fails
      sessionStorage.removeItem("token");
      sessionStorage.removeItem("UserId");
      sessionStorage.removeItem("Role");
      sessionStorage.removeItem("Email");
      sessionStorage.removeItem("isLoggedIn");
      sessionStorage.removeItem("expiryTime");
    }
  }
}

const authService = new AuthService();
export default authService;
